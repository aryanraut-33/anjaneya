import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/database/app_database.dart';
import '../../core/services/app_controller.dart';
import '../../core/theme/anjaneya_tokens.dart';
import '../../core/theme/date_formatters.dart';
import '../../stt/ptt_audio_recorder.dart';
import '../timer/rest_timer_controller.dart';

/// Locked Figma `Anjaneya — Log and Reset` screen (`10-log-and-reset.png`).
///
/// Combines:
/// - `75s` Set Rest & `100s` Exercise Relax countdown ring with exact staged cues
/// - Centre Tap-and-Hold Push-to-Talk microphone puck wired to Whisper Base EN (`int8`)
/// - Concurrent PTT + Rest Timer support (haptic-only cues while mic is held)
/// - Live transcript confirmation strip + non-blocking Gemma 4 E2B queue status pill
class LogAndRestScreen extends StatefulWidget {
  const LogAndRestScreen({
    super.key,
    required this.onOpenNeedsReview,
  });

  final VoidCallback onOpenNeedsReview;

  @override
  State<LogAndRestScreen> createState() => _LogAndRestScreenState();
}

class _LogAndRestScreenState extends State<LogAndRestScreen> {
  bool _isHoldingMic = false;
  bool _isTranscribing = false;
  int _holdElapsedSeconds = 0;
  Timer? _holdTicker;
  String? _lastTranscript;
  String _stripBadge = 'READY';
  bool _stripIsError = false;
  bool _prewarmStarted = false;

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
    super.dispose();
  }

  Future<void> _onMicPointerDown(AppController controller) async {
    if (_isHoldingMic || _isTranscribing) return;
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
        _lastTranscript = 'Microphone permission is required for offline dictation.';
        _stripBadge = 'MIC DENIED';
        _stripIsError = true;
      });
      return;
    }

    _holdTicker?.cancel();
    setState(() {
      _isHoldingMic = true;
      _holdElapsedSeconds = 0;
      _stripBadge = 'LISTENING';
      _stripIsError = false;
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
        _stripIsError = false;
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
      _isTranscribing = true;
      _stripBadge = 'TRANSCRIBING';
      _stripIsError = false;
    });

    try {
      final ready = await controller.ensureSttReady();
      if (!ready) {
        if (!mounted) return;
        setState(() {
          _isTranscribing = false;
          _lastTranscript = controller.sttError ??
              'Add a Sarvam AI or Groq API key in Settings (or install offline Whisper).';
          _stripBadge = 'STT NOT READY';
          _stripIsError = true;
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
          _isTranscribing = false;
          _lastTranscript = 'No speech detected. Try holding closer and speaking clearly.';
          _stripBadge = 'EMPTY';
          _stripIsError = false;
        });
        return;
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

      await controller.queue.enqueueTranscript(
        rawTranscript: transcript,
        sttModel: sttResult.modelLabel,
        sttLatencyMs: sttResult.latencyMs,
        capturedAt: capturedAt,
      );

      if (!mounted) return;
      setState(() {
        _isTranscribing = false;
        _lastTranscript = '"$transcript"';
        _stripBadge = 'SAVED';
        _stripIsError = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isTranscribing = false;
        _lastTranscript = e.toString();
        _stripBadge = 'STT ERROR';
        _stripIsError = true;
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
      body: SafeArea(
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
                    onOpenNeedsReview: widget.onOpenNeedsReview,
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
                            child: AnimatedScale(
                              scale: _isHoldingMic ? 1.07 : 1.0,
                              duration: const Duration(milliseconds: 120),
                              child: Container(
                                width: 118,
                                height: 118,
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: _isHoldingMic
                                        ? AnjaneyaColors.accent
                                        : AnjaneyaColors.accent
                                            .withValues(alpha: 0.35),
                                    width: _isHoldingMic ? 2.5 : 1.2,
                                  ),
                                  boxShadow: _isHoldingMic
                                      ? [
                                          BoxShadow(
                                            color: AnjaneyaColors.accent
                                                .withValues(alpha: 0.30),
                                            blurRadius: 28,
                                            spreadRadius: 4,
                                          ),
                                        ]
                                      : null,
                                ),
                                child: Container(
                                  width: 96,
                                  height: 96,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: _isHoldingMic
                                        ? AnjaneyaColors.accentPressed
                                        : AnjaneyaColors.accent,
                                  ),
                                  child: _isTranscribing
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
                                          size: 38,
                                          color: AnjaneyaColors.onAccent,
                                        ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: AnjaneyaSpace.md),
                      Center(
                        child: Text(
                          _isHoldingMic
                              ? 'LISTENING · ${AnjaneyaFormatters.mmSs(_holdElapsedSeconds)} / 00:30'
                              : _isTranscribing
                                  ? 'TRANSCRIBING (${controller.activeSttEngineLabel.toUpperCase()})...'
                                  : 'HOLD TO DICTATE SET OR MEAL',
                          style: AnjaneyaTypography.microLabel.copyWith(
                            color: _isHoldingMic
                                ? AnjaneyaColors.accent
                                : AnjaneyaColors.textMuted,
                            fontFeatures: AnjaneyaTypography.tabular,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AnjaneyaSpace.lg),
                  _TranscriptStrip(
                    text: _lastTranscript ??
                        'Hold the gold mic to dictate e.g. "Bench press set 1 60 kg 8 reps"',
                    badge: _stripBadge,
                    isError: _stripIsError,
                    isPlaceholder: _lastTranscript == null,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _CaptureHeader extends StatelessWidget {
  const _CaptureHeader({
    required this.onClose,
    required this.onOpenNeedsReview,
  });

  final VoidCallback onClose;
  final VoidCallback onOpenNeedsReview;

  @override
  Widget build(BuildContext context) {
    final controller = AppScope.of(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 6,
                    height: 6,
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      color: AnjaneyaColors.accent,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      controller.hasCloudSttKey
                          ? '${controller.activeSttEngineLabel.toUpperCase()} · BYOK'
                          : 'OFFLINE · ON-DEVICE',
                      style: AnjaneyaTypography.microLabel,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 2),
              const Text('LOG & REST', style: AnjaneyaTypography.displayTitle),
            ],
          ),
        ),
        StreamBuilder<List<RawVoiceLog>>(
          stream: controller.db.watchPendingVoiceLogs(),
          builder: (context, pendingSnap) {
            final pending = pendingSnap.data?.length ?? 0;
            return StreamBuilder<List<RawVoiceLog>>(
              stream: controller.db.watchNeedsReviewLogs(),
              builder: (context, reviewSnap) {
                final review = reviewSnap.data?.length ?? 0;
                final isProcessing = controller.queue.isProcessing;

                final String label;
                final Color textColor;
                final VoidCallback? onTap;

                if (isProcessing) {
                  label = 'PARSING...';
                  textColor = AnjaneyaColors.accent;
                  onTap = null;
                } else if (review > 0) {
                  label = 'REVIEW · $review';
                  textColor = AnjaneyaColors.accent;
                  onTap = onOpenNeedsReview;
                } else if (pending > 0) {
                  label = 'PENDING · $pending';
                  textColor = AnjaneyaColors.textPrimary;
                  onTap = () => controller.processQueueNow();
                } else {
                  label = 'ALL PARSED';
                  textColor = AnjaneyaColors.textMuted;
                  onTap = null;
                }

                return InkWell(
                  onTap: onTap,
                  borderRadius: BorderRadius.circular(AnjaneyaRadius.pill),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: AnjaneyaColors.surface,
                      borderRadius: BorderRadius.circular(AnjaneyaRadius.pill),
                      border: Border.all(
                        color: review > 0
                            ? AnjaneyaColors.accent
                            : AnjaneyaColors.hairline,
                      ),
                    ),
                    child: Text(
                      label,
                      style: AnjaneyaTypography.microLabel.copyWith(
                        color: textColor,
                      ),
                    ),
                  ),
                );
              },
            );
          },
        ),
        const SizedBox(width: 4),
        IconButton(
          tooltip: 'Close Log and Rest',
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

class _TranscriptStrip extends StatelessWidget {
  const _TranscriptStrip({
    required this.text,
    required this.badge,
    required this.isError,
    required this.isPlaceholder,
  });

  final String text;
  final String badge;
  final bool isError;
  final bool isPlaceholder;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AnjaneyaSpace.md,
        vertical: 14,
      ),
      decoration: BoxDecoration(
        color: AnjaneyaColors.surface,
        borderRadius: BorderRadius.circular(AnjaneyaRadius.sm),
        border: Border.all(
          color: isError ? AnjaneyaColors.danger : AnjaneyaColors.border,
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              text,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: isPlaceholder
                  ? AnjaneyaTypography.bodyMuted
                  : AnjaneyaTypography.body.copyWith(fontSize: 13.5),
            ),
          ),
          const SizedBox(width: AnjaneyaSpace.sm),
          Text(
            badge,
            style: AnjaneyaTypography.microLabel.copyWith(
              color: isError
                  ? AnjaneyaColors.danger
                  : badge == 'SAVED' || badge == 'LISTENING'
                      ? AnjaneyaColors.accent
                      : AnjaneyaColors.textMuted,
            ),
          ),
        ],
      ),
    );
  }
}
