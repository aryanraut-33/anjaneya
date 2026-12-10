import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';

import '../../core/database/app_database.dart';
import '../../core/theme/anjaneya_tokens.dart';
import '../../core/theme/anjaneya_widgets.dart';
import '../../core/theme/date_formatters.dart';
import '../workouts/muscle_sculpt_3d.dart';

const MethodChannel _shareChannel = MethodChannel('dev.anjaneya/share');

/// Opens a clean studio preview sheet of the 9:16 obsidian-and-gold
/// "Anjaneya Card" and exports it as a high-res PNG to Android's native Share Sheet.
Future<void> showAnjaneyaShareSheet(
  BuildContext context, {
  required DateTime date,
  required List<WorkoutSet> daySets,
  required int prsHit,
  required int currentStreak,
  String? athleteName,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AnjaneyaColors.surfaceElevated,
    builder: (sheetCtx) => _AnjaneyaShareSheet(
      date: date,
      daySets: daySets,
      prsHit: prsHit,
      currentStreak: currentStreak,
      athleteName: athleteName,
    ),
  );
}

class _AnjaneyaShareSheet extends StatefulWidget {
  const _AnjaneyaShareSheet({
    required this.date,
    required this.daySets,
    required this.prsHit,
    required this.currentStreak,
    this.athleteName,
  });

  final DateTime date;
  final List<WorkoutSet> daySets;
  final int prsHit;
  final int currentStreak;
  final String? athleteName;

  @override
  State<_AnjaneyaShareSheet> createState() => _AnjaneyaShareSheetState();
}

class _AnjaneyaShareSheetState extends State<_AnjaneyaShareSheet> {
  final GlobalKey _posterKey = GlobalKey();
  bool _exporting = false;

  Future<void> _exportAndShare() async {
    if (_exporting) return;
    setState(() => _exporting = true);
    try {
      final boundary = _posterKey.currentContext?.findRenderObject()
          as RenderRepaintBoundary?;
      if (boundary == null) return;

      final image = await boundary.toImage(pixelRatio: 3.0);
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      if (byteData == null) return;

      final bytes = byteData.buffer.asUint8List();
      final cacheDir = await getTemporaryDirectory();
      final fileName =
          'anjaneya_session_${formatLoggedDate(widget.date)}.png';
      final file = File('${cacheDir.path}/$fileName');
      await file.writeAsBytes(bytes, flush: true);

      try {
        await _shareChannel.invokeMethod('shareImage', {
          'path': file.path,
          'text': 'Trained with Anjaneya',
        });
      } on MissingPluginException {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Card saved to ${file.path}')),
          );
        }
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not export card right now.')),
        );
      }
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final summary = WorkoutDaySummary.fromSets(
      formatLoggedDate(widget.date),
      widget.daySets,
    );
    final muscles = MuscleVolumeMapper.fromSets(widget.daySets);
    final topExercises = <String>{
      for (final s in widget.daySets) s.exerciseName,
    }.take(4).toList(growable: false);

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AnjaneyaSpace.lg,
          AnjaneyaSpace.md,
          AnjaneyaSpace.lg,
          AnjaneyaSpace.lg,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 36,
              height: 4,
              decoration: BoxDecoration(
                color: AnjaneyaColors.border,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: AnjaneyaSpace.md),
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'SHARE SESSION',
                    style: AnjaneyaTypography.microLabel,
                  ),
                ),
                IconButton(
                  tooltip: 'Close',
                  visualDensity: VisualDensity.compact,
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(
                    Icons.close,
                    size: 18,
                    color: AnjaneyaColors.textSecondary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AnjaneyaSpace.sm),
            // 9:16 Studio Poster Preview
            ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 440),
              child: AspectRatio(
                aspectRatio: 9 / 16,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(AnjaneyaRadius.lg),
                  child: RepaintBoundary(
                    key: _posterKey,
                    child: _AnjaneyaPosterCanvas(
                      date: widget.date,
                      summary: summary,
                      muscles: muscles,
                      topExercises: topExercises,
                      prsHit: widget.prsHit,
                      currentStreak: widget.currentStreak,
                      athleteName: widget.athleteName,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: AnjaneyaSpace.lg),
            SizedBox(
              width: double.infinity,
              child: AnjaneyaPrimaryPillButton(
                label: _exporting ? 'Preparing Card...' : 'Share Card',
                onPressed: _exporting ? null : _exportAndShare,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AnjaneyaPosterCanvas extends StatelessWidget {
  const _AnjaneyaPosterCanvas({
    required this.date,
    required this.summary,
    required this.muscles,
    required this.topExercises,
    required this.prsHit,
    required this.currentStreak,
    this.athleteName,
  });

  final DateTime date;
  final WorkoutDaySummary summary;
  final Map<MuscleGroup, double> muscles;
  final List<String> topExercises;
  final int prsHit;
  final int currentStreak;
  final String? athleteName;

  @override
  Widget build(BuildContext context) {
    final activeLabels = muscles.keys
        .where((g) => g != MuscleGroup.neutral)
        .map((g) => g.displayName)
        .take(3)
        .toList(growable: false);

    return Container(
      decoration: BoxDecoration(
        color: AnjaneyaColors.background,
        border: Border.all(
          color: AnjaneyaColors.accent.withValues(alpha: 0.28),
          width: 1,
        ),
        borderRadius: BorderRadius.circular(AnjaneyaRadius.lg),
      ),
      child: Stack(
        children: [
          // Ambient burnished gold radial spotlight
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: const Alignment(0, -0.18),
                  radius: 0.85,
                  colors: [
                    AnjaneyaColors.accent.withValues(alpha: 0.16),
                    AnjaneyaColors.background.withValues(alpha: 0.0),
                  ],
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'ANJANEYA',
                        style: TextStyle(
                          fontFamily: AnjaneyaTypography.displayFamily,
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 2.6,
                          color: AnjaneyaColors.accent,
                        ),
                      ),
                    ),
                    Text(
                      AnjaneyaFormatters.upperWeekdayMonthDay(date),
                      style: AnjaneyaTypography.microLabel.copyWith(
                        fontSize: 8.5,
                        letterSpacing: 1.0,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                // Real ZBrush 3D sculpt composite (front only, or front + back
                // when any posterior muscle group is targeted).
                Expanded(
                  child: Center(
                    child: _PosterSculptComposite(muscles: muscles),
                  ),
                ),
                if (activeLabels.isNotEmpty) ...[
                  Text(
                    activeLabels.join('  ·  '),
                    textAlign: TextAlign.center,
                    style: AnjaneyaTypography.microLabel.copyWith(
                      fontSize: 8.5,
                      color: AnjaneyaColors.accent,
                      letterSpacing: 1.4,
                    ),
                  ),
                  const SizedBox(height: 10),
                ],
                // Feathered gold horizon divider
                Row(
                  children: [
                    Expanded(
                      child: Container(
                        height: 1,
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              Colors.transparent,
                              AnjaneyaColors.accent.withValues(alpha: 0.35),
                            ],
                          ),
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      child: Transform.rotate(
                        angle: math.pi / 4,
                        child: Container(
                          width: 3.5,
                          height: 3.5,
                          color: AnjaneyaColors.accent.withValues(alpha: 0.65),
                        ),
                      ),
                    ),
                    Expanded(
                      child: Container(
                        height: 1,
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              AnjaneyaColors.accent.withValues(alpha: 0.35),
                              Colors.transparent,
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                // Hero Volume
                Text(
                  '${AnjaneyaFormatters.wholeWithCommas(summary.totalVolumeKg)} kg',
                  textAlign: TextAlign.center,
                  style: AnjaneyaTypography.displayTitle.copyWith(
                    fontSize: 28,
                    letterSpacing: 0.6,
                    fontFeatures: AnjaneyaTypography.tabular,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '${summary.totalSets} SETS  ·  ${summary.totalReps} REPS'
                  '${prsHit > 0 ? '  ·  $prsHit ${prsHit == 1 ? 'PR' : 'PRS'}' : ''}',
                  textAlign: TextAlign.center,
                  style: AnjaneyaTypography.microLabel.copyWith(
                    fontSize: 8.5,
                    color: AnjaneyaColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 12),
                if (topExercises.isNotEmpty)
                  Text(
                    topExercises.join(' · '),
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AnjaneyaTypography.bodyMuted.copyWith(
                      fontSize: 9.5,
                      height: 1.35,
                    ),
                  ),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      (athleteName ?? 'ATHLETE').toUpperCase(),
                      style: AnjaneyaTypography.microLabel.copyWith(
                        fontSize: 8,
                        color: AnjaneyaColors.textSubtle,
                      ),
                    ),
                    if (currentStreak > 0)
                      Text(
                        '${currentStreak}D STREAK',
                        style: AnjaneyaTypography.microLabel.copyWith(
                          fontSize: 8,
                          color: AnjaneyaColors.heatmapGreen4,
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Composites the real ZBrush front sculpt (and back sculpt side-by-side
/// only when back-facing muscles are targeted) with burnished-gold muscle
/// activation overlays.
class _PosterSculptComposite extends StatelessWidget {
  const _PosterSculptComposite({required this.muscles});

  final Map<MuscleGroup, double> muscles;

  static const Set<MuscleGroup> _backMuscles = {
    MuscleGroup.back,
    MuscleGroup.triceps,
    MuscleGroup.hamstrings,
    MuscleGroup.calves,
  };

  @override
  Widget build(BuildContext context) {
    final showBack = _backMuscles.any((g) => (muscles[g] ?? 0) > 0);

    final frontLayers = <(MuscleGroup, String)>[
      (MuscleGroup.chest, 'assets/images/sculpt_front_chest.png'),
      (MuscleGroup.shoulders, 'assets/images/sculpt_front_shoulders.png'),
      (MuscleGroup.core, 'assets/images/sculpt_front_core.png'),
      (MuscleGroup.biceps, 'assets/images/sculpt_front_biceps.png'),
      (MuscleGroup.quads, 'assets/images/sculpt_front_quads.png'),
    ];

    final backLayers = <(MuscleGroup, String)>[
      (MuscleGroup.back, 'assets/images/sculpt_back_back.png'),
      (MuscleGroup.shoulders, 'assets/images/sculpt_back_shoulders.png'),
      (MuscleGroup.triceps, 'assets/images/sculpt_back_triceps.png'),
      (MuscleGroup.hamstrings, 'assets/images/sculpt_back_hamstrings.png'),
      (MuscleGroup.calves, 'assets/images/sculpt_back_calves.png'),
    ];

    Widget buildFigure(String baseAsset, List<(MuscleGroup, String)> overlays) {
      return AspectRatio(
        aspectRatio: 560 / 760,
        child: Stack(
          fit: StackFit.expand,
          children: [
            Image.asset(baseAsset, fit: BoxFit.contain),
            for (final (group, asset) in overlays)
              if ((muscles[group] ?? 0) > 0)
                Opacity(
                  opacity: muscles[group]!.clamp(0.45, 1.0),
                  child: Image.asset(asset, fit: BoxFit.contain),
                ),
          ],
        ),
      );
    }

    if (!showBack) {
      return buildFigure('assets/images/sculpt_front_base.png', frontLayers);
    }

    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Expanded(
          child: Column(
            children: [
              Expanded(
                child: buildFigure(
                  'assets/images/sculpt_front_base.png',
                  frontLayers,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                'FRONT',
                style: AnjaneyaTypography.microLabel.copyWith(
                  fontSize: 7,
                  letterSpacing: 1.0,
                  color: AnjaneyaColors.textSubtle,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 6),
        Expanded(
          child: Column(
            children: [
              Expanded(
                child: buildFigure(
                  'assets/images/sculpt_back_base.png',
                  backLayers,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                'BACK',
                style: AnjaneyaTypography.microLabel.copyWith(
                  fontSize: 7,
                  letterSpacing: 1.0,
                  color: AnjaneyaColors.textSubtle,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
