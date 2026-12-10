import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/database/app_database.dart';
import '../../core/services/app_controller.dart';
import '../../core/theme/anjaneya_tokens.dart';
import '../../core/theme/date_formatters.dart';
import '../../stt/ptt_audio_recorder.dart';
import '../queue/extraction_queue_service.dart';
import '../timer/rest_timer_controller.dart';
import '../workouts/workout_intelligence.dart';
import 'dictation_coach.dart';

enum _StripStatus {
  idle,
  listening,
  parsing,
  logged,
  neutral,
  error,
}

/// Minimal Log & Rest capture screen:
/// - `75s` Set Rest & `100s` Exercise Relax countdown ring with staged cues
/// - Centre Tap-and-Hold Push-to-Talk microphone puck
/// - Minimal inline status strip (`PARSING` -> `LOGGED` with green tick)
class LogAndRestScreen extends StatefulWidget {
  const LogAndRestScreen({super.key});

  @override
  State<LogAndRestScreen> createState() => _LogAndRestScreenState();
}

class _LogAndRestScreenState extends State<LogAndRestScreen> {
  (String badge, String message) _resolveFailureFeedback(
    String? errorNote, {
    String? transcript,
  }) {
    final note = (errorNote ?? '').trim();
    if (note.contains('API key in Settings')) {
      return (
        'KEY NEEDED',
        'Add your Groq or Gemini API key in Settings to log custom meals.',
      );
    }
    if (note.contains('Groq Cloud API error') ||
        note.contains('Gemini Cloud API error')) {
      final clean = note.replaceFirst('LlmParseException: ', '').trim();
      return ('API ERROR', clean);
    }
    if (note.contains('SocketException') ||
        note.contains('TimeoutException') ||
        note.contains('Failed host lookup')) {
      return (
        'OFFLINE',
        'No internet connection for cloud meal parsing.',
      );
    }
    return ('NOT LOGGED', DictationCoach.suggestFix(transcript));
  }

  bool _isHoldingMic = false;
  bool _isBusy = false;
  int _holdElapsedSeconds = 0;
  Timer? _holdTicker;
  Timer? _exampleTicker;
  int _exampleIndex = 0;
  String? _lastTranscript;
  String _stripBadge = '';
  _StripStatus _stripStatus = _StripStatus.idle;
  bool _prewarmStarted = false;

  @override
  void initState() {
    super.initState();
    _exampleTicker = Timer.periodic(const Duration(milliseconds: 2667), (_) {
      if (!mounted || _lastTranscript != null || _isHoldingMic || _isBusy) {
        return;
      }
      setState(() {
        _exampleIndex = (_exampleIndex + 1) % DictationCoach.examples.length;
      });
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_prewarmStarted) {
      _prewarmStarted = true;
      final controller = AppScope.of(context);
      if (!controller.hasCloudSttKey &&
          controller.hasSttModelDir &&
          !controller.isSttReady) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted) return;
          unawaited(controller.ensureSttReady());
        });
      }
    }
  }

  @override
  void dispose() {
    _holdTicker?.cancel();
    _exampleTicker?.cancel();
    super.dispose();
  }

  Future<void> _onMicPointerDown(AppController controller) async {
    if (_isHoldingMic || _isBusy) return;
    await HapticFeedback.mediumImpact();

    controller.restTimer.setMicRecording(true);
    final started = await controller.pttRecorder.startCapture(
      onAutoStop: (result) {
        unawaited(_finishCapture(controller, result));
      },
    );

    if (!mounted) return;
    if (!started) {
      controller.restTimer.setMicRecording(false);
      setState(() {
        _lastTranscript = 'Microphone permission is required for dictation.';
        _stripBadge = 'MIC DENIED';
        _stripStatus = _StripStatus.error;
      });
      return;
    }

    _holdTicker?.cancel();
    setState(() {
      _isHoldingMic = true;
      _holdElapsedSeconds = 0;
      _stripBadge = 'LISTENING';
      _stripStatus = _StripStatus.listening;
    });

    _holdTicker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted || !_isHoldingMic) return;
      setState(() => _holdElapsedSeconds += 1);
    });
  }

  Future<void> _onMicPointerUp(AppController controller) async {
    if (!_isHoldingMic) return;
    final result = await controller.pttRecorder.stopCapture();
    await _finishCapture(controller, result);
  }

  Future<void> _finishCapture(
    AppController controller,
    PttCaptureResult result,
  ) async {
    _holdTicker?.cancel();
    _holdTicker = null;
    controller.restTimer.setMicRecording(false);

    if (!mounted) return;
    setState(() {
      _isHoldingMic = false;
      _holdElapsedSeconds = 0;
    });

    if (result.status == PttCaptureStatus.tooShort) {
      setState(() {
        _lastTranscript = 'Hold the mic button while speaking (> 0.35s).';
        _stripBadge = 'TOO SHORT';
        _stripStatus = _StripStatus.neutral;
      });
      return;
    }

    if (result.status != PttCaptureStatus.captured ||
        result.pcm16Bytes == null ||
        result.pcm16Bytes!.isEmpty) {
      return;
    }

    await HapticFeedback.lightImpact();

    setState(() {
      _isBusy = true;
      _stripBadge = 'PARSING';
      _stripStatus = _StripStatus.parsing;
    });

    try {
      final ready = await controller.ensureSttReady();
      if (!ready) {
        if (!mounted) return;
        setState(() {
          _isBusy = false;
          _lastTranscript = controller.sttError ??
              'Add a Sarvam AI or Groq API key in Settings to enable voice logging.';
          _stripBadge = 'STT NOT READY';
          _stripStatus = _StripStatus.error;
        });
        return;
      }

      final sttResult = await controller.sttService.transcribePcm16(
        result.pcm16Bytes!,
      );
      final transcript = sttResult.text.trim();

      if (transcript.isEmpty) {
        if (!mounted) return;
        setState(() {
          _isBusy = false;
          _lastTranscript = DictationCoach.suggestFix('');
          _stripBadge = 'NOT LOGGED';
          _stripStatus = _StripStatus.error;
        });
        return;
      }

      if (mounted) {
        setState(() {
          _lastTranscript = '"$transcript"';
          _stripBadge = 'PARSING';
          _stripStatus = _StripStatus.parsing;
        });
      }

      // Anchor captured timestamp to the user's selected date when viewing a
      // non-today date, or exact current wall-clock for today.
      final now = DateTime.now();
      final sel = controller.selectedDate;
      final isToday =
          sel.year == now.year && sel.month == now.month && sel.day == now.day;
      final capturedAt = isToday
          ? now
          : DateTime(sel.year, sel.month, sel.day, now.hour, now.minute);

      final logId = await controller.queue.enqueueTranscript(
        rawTranscript: transcript,
        sttModel: sttResult.modelLabel,
        sttLatencyMs: sttResult.latencyMs,
        capturedAt: capturedAt,
      );

      if (controller.queue.mode == QueueMode.autoProcess) {
        await controller.queue.processPending();
        final savedLog = await controller.db.getVoiceLogById(logId);
        final didLog = savedLog?.parseStatus == VoiceLogStatus.parsed;
        final errorNote = savedLog?.errorNote;

        PrAchievement? prHit;
        if (!didLog) {
          await controller.db.deleteVoiceLog(logId);
        } else {
          final allSets = await controller.db.watchAllWorkoutSets().first;
          final justLogged =
              allSets.where((s) => s.logId == logId).firstOrNull;
          if (justLogged != null) {
            prHit = StrengthAnalytics.checkNewPr(
              candidate: justLogged,
              allSets: allSets,
            );
          }
        }

        if (!mounted) return;
        setState(() {
          _isBusy = false;
          if (didLog) {
            if (prHit != null) {
              _lastTranscript = '${prHit.shortBanner} · "$transcript"';
              _stripBadge = 'NEW PR';
              _stripStatus = _StripStatus.logged;
            } else {
              _lastTranscript = '"$transcript"';
              _stripBadge = 'LOGGED';
              _stripStatus = _StripStatus.logged;
            }
          } else {
            final (badge, message) = _resolveFailureFeedback(
              errorNote,
              transcript: transcript,
            );
            _lastTranscript = message;
            _stripBadge = badge;
            _stripStatus = _StripStatus.error;
          }
        });
      } else {
        if (!mounted) return;
        setState(() {
          _isBusy = false;
          _lastTranscript = '"$transcript"';
          _stripBadge = 'QUEUED';
          _stripStatus = _StripStatus.neutral;
        });
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isBusy = false;
        _lastTranscript = DictationCoach.suggestFix('');
        _stripBadge = 'NOT LOGGED';
        _stripStatus = _StripStatus.error;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final controller = AppScope.of(context);
    final timer = controller.restTimer;
    final activeMode = timer.activeMode;
    final isRunning = timer.isRunning;
    final isAlarm = timer.isAlarmRinging;

    final displaySeconds = isAlarm
        ? 0
        : isRunning
            ? timer.remainingSeconds
            : (activeMode?.totalSeconds ?? RestTimerMode.set75.totalSeconds);

    final ringProgress = isAlarm
        ? 1.0
        : isRunning
            ? (1.0 - timer.progress).clamp(0.0, 1.0)
            : 0.72;

    final ringSubLabel = isAlarm
        ? 'TIME UP · TAP TO SILENCE'
        : isRunning && activeMode != null
            ? '${activeMode.displayLabel} · CUES AT ${activeMode.cue1RemainingSeconds}S & ${activeMode.cue2RemainingSeconds}S'
            : 'SET REST · CUES AT 15S & 5S';

    return Scaffold(
      backgroundColor: AnjaneyaColors.background,
      body: GestureDetector(
        behavior: HitTestBehavior.translucent,
        onHorizontalDragEnd: (details) {
          if (_isHoldingMic) return;
          final vx = details.primaryVelocity ?? 0;
          if (vx < -280) {
            Navigator.of(context).pop('home');
          }
        },
        child: SafeArea(
          child: LayoutBuilder(
          builder: (context, constraints) => SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(
              AnjaneyaSpace.lg,
              AnjaneyaSpace.sm,
              AnjaneyaSpace.lg,
              AnjaneyaSpace.lg,
            ),
            child: ConstrainedBox(
              constraints: BoxConstraints(
                minHeight: math.max(
                  0,
                  constraints.maxHeight - AnjaneyaSpace.sm - AnjaneyaSpace.lg,
                ),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _CaptureHeader(
                    onClose: () => Navigator.of(context).pop(),
                  ),
                  const SizedBox(height: AnjaneyaSpace.lg),
                  Column(
                    children: [
                      Center(
                        child: GestureDetector(
                          onTap: isAlarm ? () => timer.stopAlarm() : null,
                          child: _CountdownRing(
                            progress: ringProgress,
                            timeText: AnjaneyaFormatters.mmSs(displaySeconds),
                            subtitle: ringSubLabel,
                            isAlarm: isAlarm,
                          ),
                        ),
                      ),
                      const SizedBox(height: AnjaneyaSpace.sm),
                      Center(
                        child: isAlarm
                            ? ElevatedButton(
                                onPressed: () => timer.stopAlarm(),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: AnjaneyaColors.accent,
                                  foregroundColor: AnjaneyaColors.onAccent,
                                  shape: const StadiumBorder(),
                                  minimumSize: const Size(140, 44),
                                ),
                                child: const Text(
                                  'STOP ALARM',
                                  style: TextStyle(fontWeight: FontWeight.w800),
                                ),
                              )
                            : TextButton(
                                onPressed:
                                    isRunning ? () => timer.cancel() : null,
                                child: Text(
                                  'Reset',
                                  style: AnjaneyaTypography.bodyMuted.copyWith(
                                    color: isRunning
                                        ? AnjaneyaColors.textSecondary
                                        : AnjaneyaColors.textSubtle,
                                  ),
                                ),
                              ),
                      ),
                      const SizedBox(height: AnjaneyaSpace.xs),
                      Row(
                        children: [
                          Expanded(
                            child: _TimerPresetCard(
                              label: 'SET REST',
                              durationLabel: '75s',
                              cuesLabel: 'Cues 60s · 70s',
                              isActive: activeMode == RestTimerMode.set75 &&
                                  (isRunning || isAlarm),
                              onTap: () {
                                unawaited(HapticFeedback.selectionClick());
                                unawaited(timer.start(RestTimerMode.set75));
                              },
                            ),
                          ),
                          const SizedBox(width: AnjaneyaSpace.sm),
                          Expanded(
                            child: _TimerPresetCard(
                              label: 'EXERCISE RELAX',
                              durationLabel: '100s',
                              cuesLabel: 'Cues 80s · 90s',
                              isActive:
                                  activeMode == RestTimerMode.exercise100 &&
                                      (isRunning || isAlarm),
                              onTap: () {
                                unawaited(HapticFeedback.selectionClick());
                                unawaited(
                                  timer.start(RestTimerMode.exercise100),
                                );
                              },
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: AnjaneyaSpace.lg),
                  Column(
                    children: [
                      Center(
                        child: Listener(
                          onPointerDown: (_) => _onMicPointerDown(controller),
                          onPointerUp: (_) => _onMicPointerUp(controller),
                          onPointerCancel: (_) => _onMicPointerUp(controller),
                          child: Semantics(
                            button: true,
                            label: 'Hold to dictate workout set or meal',
                            child: _Tactile3dMicPuck(
                              isPressed: _isHoldingMic,
                              isBusy: _isBusy,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: AnjaneyaSpace.md),
                      Center(
                        child: Text(
                          _isHoldingMic
                              ? 'LISTENING · ${AnjaneyaFormatters.mmSs(_holdElapsedSeconds)} / 00:30'
                              : _isBusy
                                  ? 'PARSING...'
                                  : 'HOLD TO DICTATE SET OR MEAL',
                          style: AnjaneyaTypography.microLabel.copyWith(
                            color: _isHoldingMic
                                ? AnjaneyaColors.accent
                                : AnjaneyaColors.textMuted,
                            fontFeatures: AnjaneyaTypography.tabular,
                          ),
                        ),
                      ),
                      AnimatedSize(
                        duration: const Duration(milliseconds: 180),
                        curve: Curves.easeOutCubic,
                        child: _isHoldingMic
                            ? Padding(
                                padding: const EdgeInsets.only(top: 8),
                                child: Column(
                                  key: const Key('live_dictation_cue'),
                                  children: [
                                    Text(
                                      'Workout: [Exercise] · set # · weight / bodyweight · # reps',
                                      textAlign: TextAlign.center,
                                      style:
                                          AnjaneyaTypography.bodyMuted.copyWith(
                                        fontSize: 11,
                                        color: AnjaneyaColors.textSecondary,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      'Meal: [Breakfast / Lunch / Dinner / Snacks] · food & qty',
                                      textAlign: TextAlign.center,
                                      style:
                                          AnjaneyaTypography.bodyMuted.copyWith(
                                        fontSize: 11,
                                        color: AnjaneyaColors.textMuted,
                                      ),
                                    ),
                                  ],
                                ),
                              )
                            : const SizedBox.shrink(),
                      ),
                    ],
                  ),
                  const SizedBox(height: AnjaneyaSpace.lg),
                  _TranscriptStrip(
                    text: _lastTranscript ??
                        DictationCoach.examples[_exampleIndex].sample,
                    badge: _lastTranscript == null
                        ? DictationCoach.examples[_exampleIndex].label
                        : _stripBadge,
                    status: _stripStatus,
                    isPlaceholder: _lastTranscript == null,
                  ),
                ],
              ),
            ),
          ),
        ),
        ),
      ),
    );
  }
}

class _CaptureHeader extends StatelessWidget {
  const _CaptureHeader({required this.onClose});

  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        const Expanded(
          child: Text('LOG', style: AnjaneyaTypography.displayTitle),
        ),
        IconButton(
          tooltip: 'Close Log',
          onPressed: onClose,
          icon: const Icon(
            Icons.close,
            color: AnjaneyaColors.textSecondary,
          ),
        ),
      ],
    );
  }
}

class _CountdownRing extends StatelessWidget {
  const _CountdownRing({
    required this.progress,
    required this.timeText,
    required this.subtitle,
    required this.isAlarm,
  });

  final double progress;
  final String timeText;
  final String subtitle;
  final bool isAlarm;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 212,
      height: 212,
      child: CustomPaint(
        painter: _CountdownRingPainter(
          progress: progress,
          isAlarm: isAlarm,
        ),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                timeText,
                style: AnjaneyaTypography.timerDisplay.copyWith(
                  color: isAlarm
                      ? AnjaneyaColors.accent
                      : AnjaneyaColors.textPrimary,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                subtitle,
                textAlign: TextAlign.center,
                style: AnjaneyaTypography.microLabel.copyWith(
                  fontSize: 9.5,
                  color: isAlarm
                      ? AnjaneyaColors.accent
                      : AnjaneyaColors.textMuted,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CountdownRingPainter extends CustomPainter {
  const _CountdownRingPainter({
    required this.progress,
    required this.isAlarm,
  });

  final double progress;
  final bool isAlarm;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    const stroke = 5.0;
    final radius = (size.width / 2) - stroke;
    const startAngle = -math.pi / 2;

    final trackPaint = Paint()
      ..color = AnjaneyaColors.trackMuted
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke;

    final arcPaint = Paint()
      ..color = AnjaneyaColors.accent
      ..style = PaintingStyle.stroke
      ..strokeWidth = isAlarm ? stroke + 1.5 : stroke
      ..strokeCap = StrokeCap.round;

    canvas.drawCircle(center, radius, trackPaint);
    if (progress > 0.005) {
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        startAngle,
        2 * math.pi * progress.clamp(0.0, 1.0),
        false,
        arcPaint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _CountdownRingPainter oldDelegate) {
    return oldDelegate.progress != progress || oldDelegate.isAlarm != isAlarm;
  }
}

class _TimerPresetCard extends StatelessWidget {
  const _TimerPresetCard({
    required this.label,
    required this.durationLabel,
    required this.cuesLabel,
    required this.isActive,
    required this.onTap,
  });

  final String label;
  final String durationLabel;
  final String cuesLabel;
  final bool isActive;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AnjaneyaRadius.sm),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.all(AnjaneyaSpace.md),
        decoration: BoxDecoration(
          color: AnjaneyaColors.surface,
          borderRadius: BorderRadius.circular(AnjaneyaRadius.sm),
          border: Border.all(
            color: isActive ? AnjaneyaColors.accent : AnjaneyaColors.border,
            width: isActive ? 1.2 : 1,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: AnjaneyaTypography.microLabel),
            const SizedBox(height: 6),
            Text(
              durationLabel,
              style: AnjaneyaTypography.metricLarge.copyWith(
                color: isActive
                    ? AnjaneyaColors.accent
                    : AnjaneyaColors.textPrimary,
              ),
            ),
            const SizedBox(height: 4),
            Text(cuesLabel, style: AnjaneyaTypography.bodyMuted),
          ],
        ),
      ),
    );
  }
}

class _Tactile3dMicPuck extends StatefulWidget {
  const _Tactile3dMicPuck({
    required this.isPressed,
    required this.isBusy,
  });

  final bool isPressed;
  final bool isBusy;

  @override
  State<_Tactile3dMicPuck> createState() => _Tactile3dMicPuckState();
}

class _Tactile3dMicPuckState extends State<_Tactile3dMicPuck>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulseCtrl;

  @override
  void initState() {
    super.initState();
    _pulseCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1150),
    );
    if (widget.isPressed) {
      _pulseCtrl.repeat();
    }
  }

  @override
  void didUpdateWidget(covariant _Tactile3dMicPuck oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isPressed && !_pulseCtrl.isAnimating) {
      _pulseCtrl.repeat();
    } else if (!widget.isPressed && _pulseCtrl.isAnimating) {
      _pulseCtrl.stop();
      _pulseCtrl.value = 0;
    }
  }

  @override
  void dispose() {
    _pulseCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final pressed = widget.isPressed;
    return SizedBox(
      width: 132,
      height: 132,
      child: Stack(
        alignment: Alignment.center,
        children: [
          if (pressed)
            AnimatedBuilder(
              animation: _pulseCtrl,
              builder: (_, _) {
                final t = _pulseCtrl.value;
                return Transform.scale(
                  scale: 0.90 + t * 0.24,
                  child: Container(
                    width: 116,
                    height: 116,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: AnjaneyaColors.accent
                            .withValues(alpha: (1.0 - t) * 0.45),
                        width: 1.6,
                      ),
                    ),
                  ),
                );
              },
            ),
          // Recessed obsidian chassis bezel
          Container(
            width: 118,
            height: 118,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Color(0xFF040406),
                  Color(0xFF14151C),
                ],
              ),
              border: Border.all(
                color: pressed
                    ? AnjaneyaColors.accent.withValues(alpha: 0.65)
                    : const Color(0x28FFFFFF),
                width: pressed ? 1.4 : 0.9,
              ),
              boxShadow: [
                if (pressed)
                  BoxShadow(
                    color: AnjaneyaColors.accent.withValues(alpha: 0.22),
                    blurRadius: 24,
                    spreadRadius: 2,
                  ),
              ],
            ),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 110),
              curve: Curves.easeOutCubic,
              transform: Matrix4.translationValues(0, pressed ? 2.5 : -1.0, 0),
              width: pressed ? 92 : 96,
              height: pressed ? 92 : 96,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  center: pressed
                      ? const Alignment(0.0, 0.15)
                      : const Alignment(-0.28, -0.35),
                  radius: 0.95,
                  colors: pressed
                      ? const [
                          Color(0xFFC8A068),
                          Color(0xFFAE864E),
                          Color(0xFF8C6837),
                        ]
                      : const [
                          Color(0xFFF3D9AD),
                          Color(0xFFD4AF7A),
                          Color(0xFF9F7A46),
                        ],
                  stops: const [0.0, 0.56, 1.0],
                ),
                border: Border.all(
                  color: pressed
                      ? const Color(0x40000000)
                      : const Color(0x80FFF4DE),
                  width: 1.1,
                ),
                boxShadow: pressed
                    ? const [
                        BoxShadow(
                          color: Color(0xCC000000),
                          offset: Offset(0, 2),
                          blurRadius: 6,
                        ),
                      ]
                    : const [
                        BoxShadow(
                          color: Color(0xDD000000),
                          offset: Offset(0, 10),
                          blurRadius: 18,
                          spreadRadius: -2,
                        ),
                        BoxShadow(
                          color: Color(0x30D4AF7A),
                          offset: Offset(0, 4),
                          blurRadius: 16,
                          spreadRadius: -4,
                        ),
                      ],
              ),
              child: widget.isBusy
                  ? const Center(
                      child: SizedBox(
                        width: 28,
                        height: 28,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.5,
                          color: AnjaneyaColors.onAccent,
                        ),
                      ),
                    )
                  : const Icon(
                      Icons.mic_rounded,
                      size: 36,
                      color: AnjaneyaColors.onAccent,
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TranscriptStrip extends StatelessWidget {
  const _TranscriptStrip({
    required this.text,
    required this.badge,
    required this.status,
    required this.isPlaceholder,
  });

  final String text;
  final String badge;
  final _StripStatus status;
  final bool isPlaceholder;

  @override
  Widget build(BuildContext context) {
    final isError = status == _StripStatus.error;
    final isLogged = status == _StripStatus.logged;
    final badgeColor = switch (status) {
      _StripStatus.logged => AnjaneyaColors.success,
      _StripStatus.parsing || _StripStatus.listening => AnjaneyaColors.accent,
      _StripStatus.error => AnjaneyaColors.danger,
      _StripStatus.idle || _StripStatus.neutral => AnjaneyaColors.textMuted,
    };

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AnjaneyaSpace.md,
        vertical: 14,
      ),
      decoration: BoxDecoration(
        color: AnjaneyaColors.surface,
        borderRadius: BorderRadius.circular(AnjaneyaRadius.sm),
        border: Border.all(
          color: isError
              ? AnjaneyaColors.danger
              : isLogged
                  ? AnjaneyaColors.success.withValues(alpha: 0.45)
                  : AnjaneyaColors.border,
        ),
      ),
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 280),
        switchInCurve: Curves.easeOutCubic,
        switchOutCurve: Curves.easeInCubic,
        child: Row(
          key: ValueKey('$isPlaceholder|$text|$badge'),
          children: [
            Expanded(
              child: Text(
                text,
                maxLines: isError ? 3 : 2,
                overflow: TextOverflow.ellipsis,
                style: isPlaceholder
                    ? AnjaneyaTypography.bodyMuted
                    : AnjaneyaTypography.body.copyWith(fontSize: 13.5),
              ),
            ),
            if (badge.isNotEmpty) ...[
              const SizedBox(width: AnjaneyaSpace.sm),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (isLogged) ...[
                    const Icon(
                      Icons.check_circle_rounded,
                      size: 15,
                      color: AnjaneyaColors.success,
                    ),
                    const SizedBox(width: 4),
                  ],
                  Text(
                    badge,
                    style: AnjaneyaTypography.microLabel.copyWith(
                      color: isPlaceholder
                          ? AnjaneyaColors.accent.withValues(alpha: 0.78)
                          : badgeColor,
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}
