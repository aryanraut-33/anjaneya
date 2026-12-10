import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../../core/database/app_database.dart';
import '../../core/theme/anjaneya_tokens.dart';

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

    // Scale gently so 1 set glows clearly (0.59) and 3+ sets reach full gold (1.0)
    return scores.map(
      (group, raw) => MapEntry(group, (0.35 + raw * 0.24).clamp(0.0, 1.0)),
    );
  }
}

/// Cached offline Three.js + GLB asset bundle so tab switches stay instant.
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

/// Interactive matte-obsidian & burnished-gold Three.js 3D human figure card
/// powered by the bundled ZBrush `human_body.glb` sculpt.
class MuscleSculpt3dCard extends StatefulWidget {
  const MuscleSculpt3dCard({
    super.key,
    required this.sets,
  });

  final List<WorkoutSet> sets;

  @override
  State<MuscleSculpt3dCard> createState() => _MuscleSculpt3dCardState();
}

class _MuscleSculpt3dCardState extends State<MuscleSculpt3dCard> {
  WebViewController? _webController;
  bool _pageReady = false;
  bool _showingBack = false;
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
            _injectModelAndActivations();
          },
        ),
      );

    setState(() => _webController = controller);

    try {
      final bundle = await _SculptAssetBundle.load();
      if (!mounted) return;
      _modelBase64 = bundle.modelBase64;
      await controller.loadHtmlString(bundle.html);
    } catch (_) {
      // Gracefully keep dark studio canvas if asset bundle is unavailable.
    }
  }

  void _injectModelAndActivations() {
    final ctrl = _webController;
    final b64 = _modelBase64;
    if (ctrl == null || !_pageReady || b64 == null) return;
    unawaited(ctrl.runJavaScript("window.loadModelBase64('$b64');"));
    _pushActivations(force: true);
  }

  String _activationsJson() {
    final map = MuscleVolumeMapper.fromSets(widget.sets);
    final payload = <String, double>{
      for (final e in map.entries)
        if (e.key != MuscleGroup.neutral) e.key.name: e.value,
    };
    return jsonEncode(payload);
  }

  void _pushActivations({bool force = false}) {
    final ctrl = _webController;
    if (ctrl == null || !_pageReady) return;
    final json = _activationsJson();
    if (!force && json == _lastActivationJson) return;
    _lastActivationJson = json;
    final escaped = jsonEncode(json);
    unawaited(ctrl.runJavaScript('window.setMuscleActivations($escaped);'));
  }

  @override
  void didUpdateWidget(covariant MuscleSculpt3dCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    _pushActivations();
  }

  void _toggleFrontBack() {
    setState(() => _showingBack = !_showingBack);
    final ctrl = _webController;
    if (ctrl != null && _pageReady) {
      final side = _showingBack ? 'back' : 'front';
      unawaited(ctrl.runJavaScript("window.setView('$side');"));
    }
  }

  @override
  Widget build(BuildContext context) {
    final activations = MuscleVolumeMapper.fromSets(widget.sets);
    final activeLabels = activations.entries
        .where((e) => e.key != MuscleGroup.neutral && e.value >= 0.45)
        .toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final summaryLine = activeLabels.isEmpty
        ? 'DRAG TO ROTATE · 3D ANATOMY'
        : activeLabels.take(3).map((e) => e.key.displayName).join(' · ');

    return Container(
      height: 268,
      decoration: BoxDecoration(
        color: AnjaneyaColors.surface,
        borderRadius: BorderRadius.circular(AnjaneyaRadius.lg),
        border: Border.all(color: AnjaneyaColors.hairline, width: 0.9),
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          const Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: Alignment(0.0, -0.1),
                  radius: 0.95,
                  colors: [
                    Color(0xFF1A1B23),
                    Color(0xFF0C0D11),
                    Color(0xFF08090C),
                  ],
                  stops: [0.0, 0.58, 1.0],
                ),
              ),
            ),
          ),
          Positioned.fill(
            child: _webController != null
                ? WebViewWidget(
                    controller: _webController!,
                    gestureRecognizers: <Factory<OneSequenceGestureRecognizer>>{
                      Factory<HorizontalDragGestureRecognizer>(
                        () => HorizontalDragGestureRecognizer(),
                      ),
                    },
                  )
                : const SizedBox.shrink(),
          ),
          Positioned(
            left: AnjaneyaSpace.md,
            top: 12,
            child: IgnorePointer(
              child: Text(
                'MUSCLE FOCUS',
                style: AnjaneyaTypography.microLabel.copyWith(
                  color: AnjaneyaColors.textSubtle,
                ),
              ),
            ),
          ),
          Positioned(
            right: 12,
            top: 8,
            child: InkWell(
              onTap: _toggleFrontBack,
              borderRadius: BorderRadius.circular(AnjaneyaRadius.pill),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: AnjaneyaColors.surfaceElevated.withValues(alpha: 0.78),
                  borderRadius: BorderRadius.circular(AnjaneyaRadius.pill),
                  border: Border.all(color: AnjaneyaColors.glassBorder),
                ),
                child: Text(
                  _showingBack ? 'BACK' : 'FRONT',
                  style: AnjaneyaTypography.microLabel.copyWith(
                    fontSize: 9.5,
                    color: AnjaneyaColors.textSecondary,
                  ),
                ),
              ),
            ),
          ),
          Positioned(
            left: AnjaneyaSpace.md,
            right: AnjaneyaSpace.md,
            bottom: 10,
            child: IgnorePointer(
              child: Text(
                summaryLine,
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AnjaneyaTypography.microLabel.copyWith(
                  fontSize: 10,
                  color: activeLabels.isEmpty
                      ? AnjaneyaColors.textSubtle
                      : AnjaneyaColors.accent,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
