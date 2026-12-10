import 'dart:async';
import 'dart:convert';
import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../../core/database/app_database.dart';
import '../../core/theme/anjaneya_tokens.dart';
import 'workout_intelligence.dart';

/// Major anatomical muscle groups illuminated on the 3D Workouts sculpt.
enum MuscleGroup {
  neutral,
  chest,
  shoulders,
  back,
  biceps,
  triceps,
  core,
  quads,
  hamstrings,
  calves,
}

extension MuscleGroupLabel on MuscleGroup {
  String get displayName => switch (this) {
        MuscleGroup.neutral => '',
        MuscleGroup.chest => 'CHEST',
        MuscleGroup.shoulders => 'SHOULDERS',
        MuscleGroup.back => 'BACK',
        MuscleGroup.biceps => 'BICEPS',
        MuscleGroup.triceps => 'TRICEPS',
        MuscleGroup.core => 'CORE',
        MuscleGroup.quads => 'QUADS',
        MuscleGroup.hamstrings => 'GLUTES & HAMS',
        MuscleGroup.calves => 'CALVES',
      };
}

/// Maps logged [WorkoutSet] entries into normalized `[0.0, 1.0]` activation
/// intensities per [MuscleGroup] so the 3D human figure glows in burnished gold
/// proportional to the day's training focus.
class MuscleVolumeMapper {
  static Map<MuscleGroup, double> fromSets(List<WorkoutSet> sets) {
    final scores = <MuscleGroup, double>{};

    void add(MuscleGroup group, double weight) {
      scores[group] = (scores[group] ?? 0) + weight;
    }

    for (final set in sets) {
      final name = set.exerciseName.toLowerCase();
      var matched = false;

      if (name.contains('incline') &&
          (name.contains('press') || name.contains('bench'))) {
        add(MuscleGroup.chest, 1.0);
        add(MuscleGroup.shoulders, 0.55);
        add(MuscleGroup.triceps, 0.40);
        matched = true;
      } else if (name.contains('bench') ||
          name.contains('chest') ||
          name.contains('pec') ||
          name.contains('fly') ||
          name.contains('push up') ||
          name.contains('pushup') ||
          name.contains('dip')) {
        add(MuscleGroup.chest, 1.0);
        add(MuscleGroup.triceps, 0.45);
        add(MuscleGroup.shoulders, 0.35);
        matched = true;
      }

      if (name.contains('overhead') ||
          name.contains('shoulder') ||
          name.contains('military') ||
          name.contains('arnold') ||
          name.contains('lateral raise') ||
          name.contains('front raise') ||
          name.contains('rear delt') ||
          name.contains('face pull') ||
          name.contains('shrug')) {
        add(MuscleGroup.shoulders, 1.0);
        if (name.contains('press')) add(MuscleGroup.triceps, 0.35);
        if (name.contains('face pull') || name.contains('rear')) {
          add(MuscleGroup.back, 0.40);
        }
        matched = true;
      }

      if (name.contains('pulldown') ||
          name.contains('pull down') ||
          name.contains('pull up') ||
          name.contains('pullup') ||
          name.contains('chin up') ||
          name.contains('chinup') ||
          name.contains('row') ||
          name.contains('lat')) {
        add(MuscleGroup.back, 1.0);
        add(MuscleGroup.biceps, 0.50);
        matched = true;
      }

      if (name.contains('deadlift') || name.contains('rdl')) {
        add(MuscleGroup.back, 0.85);
        add(MuscleGroup.hamstrings, 1.0);
        add(MuscleGroup.core, 0.40);
        matched = true;
      }

      if (name.contains('squat') ||
          name.contains('leg press') ||
          name.contains('lunge') ||
          name.contains('split squat') ||
          name.contains('leg extension') ||
          name.contains('hack')) {
        add(MuscleGroup.quads, 1.0);
        add(MuscleGroup.hamstrings, 0.45);
        add(MuscleGroup.core, 0.35);
        matched = true;
      }

      if (name.contains('leg curl') ||
          name.contains('hamstring') ||
          name.contains('hip thrust') ||
          name.contains('glute')) {
        add(MuscleGroup.hamstrings, 1.0);
        matched = true;
      }

      if (name.contains('calf') || name.contains('calves')) {
        add(MuscleGroup.calves, 1.0);
        matched = true;
      }

      if (name.contains('bicep') ||
          name.contains('hammer curl') ||
          name.contains('preacher') ||
          (name.contains('curl') && !name.contains('leg'))) {
        add(MuscleGroup.biceps, 1.0);
        matched = true;
      }

      if (name.contains('tricep') ||
          name.contains('pushdown') ||
          name.contains('push down') ||
          name.contains('skull') ||
          name.contains('kickback')) {
        add(MuscleGroup.triceps, 1.0);
        matched = true;
      }

      if (name.contains('plank') ||
          name.contains('crunch') ||
          name.contains('ab ') ||
          name.contains('abs') ||
          name.contains('leg raise') ||
          name.contains('russian twist')) {
        add(MuscleGroup.core, 1.0);
        matched = true;
      }

      if (!matched) {
        add(MuscleGroup.core, 0.5);
      }
    }

    if (scores.isEmpty) return const {};

    return scores.map(
      (group, raw) => MapEntry(group, (0.35 + raw * 0.24).clamp(0.0, 1.0)),
    );
  }
}

/// Cached offline Three.js + GLB asset bundle so previews and modals load fast.
class _SculptAssetBundle {
  static Future<_SculptAssetBundle>? _cachedFuture;

  const _SculptAssetBundle({
    required this.html,
    required this.modelBase64,
  });

  final String html;
  final String modelBase64;

  static Future<_SculptAssetBundle> load() {
    return _cachedFuture ??= _loadInternal();
  }

  static Future<_SculptAssetBundle> _loadInternal() async {
    final results = await Future.wait<Object>([
      rootBundle.loadString('assets/three/sculpt_viewer.html'),
      rootBundle.loadString('assets/three/three.min.js'),
      rootBundle.loadString('assets/three/GLTFLoader.js'),
      rootBundle.load('assets/models/human_body.glb'),
    ]);

    final template = results[0] as String;
    final threeJs = results[1] as String;
    final gltfLoaderJs = results[2] as String;
    final glbBytes = results[3] as ByteData;

    final html = template
        .replaceFirst('__THREE_JS__', threeJs)
        .replaceFirst('__GLTF_LOADER_JS__', gltfLoaderJs);
    final b64 = base64Encode(glbBytes.buffer.asUint8List());
    return _SculptAssetBundle(html: html, modelBase64: b64);
  }
}

/// Floating frosted-glass button containing a live mini 3D human figure,
/// positioned in the bottom-right corner above the navigation dock on Workouts.
class MuscleSculptFloatingButton extends StatelessWidget {
  const MuscleSculptFloatingButton({
    super.key,
    required this.sets,
    this.allSets = const [],
    this.referenceDate,
  });

  final List<WorkoutSet> sets;
  final List<WorkoutSet> allSets;
  final DateTime? referenceDate;

  @override
  Widget build(BuildContext context) {
    final hasActiveMuscles = MuscleVolumeMapper.fromSets(sets).isNotEmpty;

    return Semantics(
      button: true,
      label: 'Open 3D Muscle Focus',
      child: GestureDetector(
        onTap: () => showMuscleSculptModal(
          context,
          sets: sets,
          allSets: allSets,
          referenceDate: referenceDate,
        ),
        child: ClipOval(
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
            child: Container(
              width: 86,
              height: 86,
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AnjaneyaColors.dockSurface,
                border: Border.all(
                  color: hasActiveMuscles
                      ? AnjaneyaColors.accent.withValues(alpha: 0.65)
                      : AnjaneyaColors.glassBorder,
                  width: hasActiveMuscles ? 1.2 : 0.9,
                ),
                boxShadow: [
                  const BoxShadow(
                    color: Color(0xBB000000),
                    blurRadius: 18,
                    offset: Offset(0, 6),
                  ),
                  if (hasActiveMuscles)
                    BoxShadow(
                      color: AnjaneyaColors.accent.withValues(alpha: 0.18),
                      blurRadius: 16,
                    ),
                ],
              ),
              child: IgnorePointer(
                child: _ThreeJsSculptCanvas(
                  sets: sets,
                  previewMode: true,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Opens a full-screen blurred translucent-black overlay showcasing the
/// interactive 3D human figure at ~65% of the screen height.
Future<void> showMuscleSculptModal(
  BuildContext context, {
  required List<WorkoutSet> sets,
  List<WorkoutSet> allSets = const [],
  DateTime? referenceDate,
}) {
  return showGeneralDialog<void>(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'Close 3D Muscle Focus',
    barrierColor: const Color(0x00000000),
    transitionDuration: const Duration(milliseconds: 240),
    pageBuilder: (dialogCtx, _, _) => _MuscleSculptModalOverlay(
      sets: sets,
      allSets: allSets,
      referenceDate: referenceDate ?? DateTime.now(),
    ),
    transitionBuilder: (_, animation, _, child) {
      final curved = CurvedAnimation(
        parent: animation,
        curve: Curves.easeOutCubic,
        reverseCurve: Curves.easeInCubic,
      );
      return FadeTransition(
        opacity: curved,
        child: ScaleTransition(
          scale: Tween<double>(begin: 0.96, end: 1.0).animate(curved),
          child: child,
        ),
      );
    },
  );
}

class _MuscleSculptModalOverlay extends StatefulWidget {
  const _MuscleSculptModalOverlay({
    required this.sets,
    required this.allSets,
    required this.referenceDate,
  });

  final List<WorkoutSet> sets;
  final List<WorkoutSet> allSets;
  final DateTime referenceDate;

  @override
  State<_MuscleSculptModalOverlay> createState() =>
      _MuscleSculptModalOverlayState();
}

class _MuscleSculptModalOverlayState extends State<_MuscleSculptModalOverlay> {
  bool _showRecoveryMode = false;

  @override
  Widget build(BuildContext context) {
    final screenH = MediaQuery.sizeOf(context).height;
    final figureHeight = (screenH * 0.65).clamp(320.0, 620.0);
    final recovery = MuscleRecoveryAnalyzer.compute(
      allSets: widget.allSets.isNotEmpty ? widget.allSets : widget.sets,
      referenceDate: widget.referenceDate,
    );

    return Material(
      type: MaterialType.transparency,
      child: Stack(
        children: [
          // Blurred translucent obsidian backdrop (tap anywhere outside to dismiss)
          Positioned.fill(
            child: GestureDetector(
              onTap: () => Navigator.of(context).pop(),
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
                child: Container(color: const Color(0xC6050508)),
              ),
            ),
          ),
          SafeArea(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AnjaneyaSpace.lg,
                    AnjaneyaSpace.sm,
                    AnjaneyaSpace.md,
                    AnjaneyaSpace.xs,
                  ),
                  child: Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'MUSCLE FOCUS',
                          style: AnjaneyaTypography.displayTitle,
                        ),
                      ),
                      IconButton(
                        tooltip: 'Close Muscle Focus',
                        onPressed: () => Navigator.of(context).pop(),
                        icon: const Icon(
                          Icons.close,
                          color: AnjaneyaColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                // Quiet 2-mode pill toggle: Today | 72h Recovery
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Container(
                    padding: const EdgeInsets.all(3),
                    decoration: BoxDecoration(
                      color: AnjaneyaColors.surface.withValues(alpha: 0.75),
                      borderRadius: BorderRadius.circular(AnjaneyaRadius.pill),
                      border: Border.all(color: AnjaneyaColors.hairline),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _SculptModeChip(
                          label: 'Today',
                          selected: !_showRecoveryMode,
                          onTap: () =>
                              setState(() => _showRecoveryMode = false),
                        ),
                        _SculptModeChip(
                          label: '72h Recovery',
                          selected: _showRecoveryMode,
                          onTap: () => setState(() => _showRecoveryMode = true),
                        ),
                      ],
                    ),
                  ),
                ),
                const Spacer(),
                SizedBox(
                  height: figureHeight,
                  width: double.infinity,
                  child: _ThreeJsSculptCanvas(
                    sets: widget.sets,
                    recoveringActivations: _showRecoveryMode
                        ? recovery.recoveringActivations
                        : const {},
                    recoveryMode: _showRecoveryMode,
                    previewMode: false,
                  ),
                ),
                const Spacer(),
                SizedBox(
                  height: 40,
                  child: _showRecoveryMode
                      ? Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: const [
                            _RecoveryLegendDot(
                              color: Color(0xFFFACC15),
                              label: 'Current',
                            ),
                            SizedBox(width: 16),
                            _RecoveryLegendDot(
                              color: Color(0xFFEF4444),
                              label: 'Prev (24–48h)',
                            ),
                            SizedBox(width: 16),
                            _RecoveryLegendDot(
                              color: Color(0xFF22C55E),
                              label: 'Ready',
                            ),
                          ],
                        )
                      : null,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SculptModeChip extends StatelessWidget {
  const _SculptModeChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        decoration: BoxDecoration(
          color: selected ? AnjaneyaColors.accentTint : Colors.transparent,
          borderRadius: BorderRadius.circular(AnjaneyaRadius.pill),
        ),
        child: Text(
          label,
          style: AnjaneyaTypography.microLabel.copyWith(
            fontSize: 10.5,
            letterSpacing: 0.6,
            color: selected
                ? AnjaneyaColors.accent
                : AnjaneyaColors.textMuted,
          ),
        ),
      ),
    );
  }
}

class _RecoveryLegendDot extends StatelessWidget {
  const _RecoveryLegendDot({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: AnjaneyaTypography.microLabel.copyWith(
            fontSize: 9.5,
            letterSpacing: 0.3,
            color: AnjaneyaColors.textSecondary,
          ),
        ),
      ],
    );
  }
}

class _ThreeJsSculptCanvas extends StatefulWidget {
  const _ThreeJsSculptCanvas({
    required this.sets,
    required this.previewMode,
    this.recoveringActivations = const {},
    this.recoveryMode = false,
  });

  final List<WorkoutSet> sets;
  final bool previewMode;
  final Map<MuscleGroup, double> recoveringActivations;
  final bool recoveryMode;

  @override
  State<_ThreeJsSculptCanvas> createState() => _ThreeJsSculptCanvasState();
}

class _ThreeJsSculptCanvasState extends State<_ThreeJsSculptCanvas> {
  WebViewController? _webController;
  bool _pageReady = false;
  String? _lastActivationJson;
  String? _modelBase64;

  bool get _webViewSupported => WebViewPlatform.instance != null;

  @override
  void initState() {
    super.initState();
    if (_webViewSupported) {
      _initWebView();
    }
  }

  Future<void> _initWebView() async {
    final controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(const Color(0x00000000))
      ..setNavigationDelegate(
        NavigationDelegate(
          onPageFinished: (_) {
            if (!mounted) return;
            _pageReady = true;
            _injectModelAndState();
          },
        ),
      );

    setState(() => _webController = controller);

    try {
      final bundle = await _SculptAssetBundle.load();
      if (!mounted) return;
      _modelBase64 = bundle.modelBase64;
      await controller.loadHtmlString(
        bundle.html,
        baseUrl: 'https://anjaneya.local/',
      );
    } catch (_) {
      // Gracefully keep fallback visual if asset bundle is unavailable.
    }
  }

  void _injectModelAndState() {
    final ctrl = _webController;
    final b64 = _modelBase64;
    if (ctrl == null || !_pageReady || b64 == null) return;
    unawaited(ctrl.runJavaScript('window.setPreviewMode(${widget.previewMode});'));
    unawaited(ctrl.runJavaScript("window.loadModelBase64('$b64');"));
    _pushActivations(force: true);
  }

  void setView(String side) {
    final ctrl = _webController;
    if (ctrl != null && _pageReady) {
      unawaited(ctrl.runJavaScript("window.setView('$side');"));
    }
  }

  String _activationsJson() {
    final map = MuscleVolumeMapper.fromSets(widget.sets);
    final payload = <String, double>{
      for (final e in map.entries)
        if (e.key != MuscleGroup.neutral) e.key.name: e.value,
    };
    return jsonEncode(payload);
  }

  String _recoveryJson() {
    final payload = <String, double>{
      for (final e in widget.recoveringActivations.entries)
        if (e.key != MuscleGroup.neutral) e.key.name: e.value,
    };
    return jsonEncode(payload);
  }

  void _pushActivations({bool force = false}) {
    final ctrl = _webController;
    if (ctrl == null || !_pageReady) return;
    final todayJson = _activationsJson();
    final recJson = _recoveryJson();
    final combinedKey = '$todayJson|$recJson|${widget.recoveryMode}';
    if (!force && combinedKey == _lastActivationJson) return;
    _lastActivationJson = combinedKey;
    final escapedToday = jsonEncode(todayJson);
    final escapedRec = jsonEncode(recJson);
    unawaited(
      ctrl.runJavaScript(
        'window.setMuscleRecovery($escapedToday, $escapedRec, ${widget.recoveryMode});',
      ),
    );
  }

  @override
  void didUpdateWidget(covariant _ThreeJsSculptCanvas oldWidget) {
    super.didUpdateWidget(oldWidget);
    _pushActivations();
  }

  @override
  Widget build(BuildContext context) {
    if (_webController == null) {
      // Clean fallback for unit/widget tests without Android WebView platform.
      return Center(
        child: Icon(
          Icons.accessibility_new_rounded,
          size: widget.previewMode ? 28 : 96,
          color: MuscleVolumeMapper.fromSets(widget.sets).isNotEmpty
              ? AnjaneyaColors.accent
              : AnjaneyaColors.textMuted,
        ),
      );
    }

    return WebViewWidget(
      controller: _webController!,
      gestureRecognizers: widget.previewMode
          ? const <Factory<OneSequenceGestureRecognizer>>{}
          : <Factory<OneSequenceGestureRecognizer>>{
              Factory<EagerGestureRecognizer>(() => EagerGestureRecognizer()),
            },
    );
  }
}
