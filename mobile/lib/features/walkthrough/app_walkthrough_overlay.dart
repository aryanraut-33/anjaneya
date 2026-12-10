import 'dart:ui';

import 'package:material_ui/material_ui.dart';

import '../../core/theme/anjaneya_tokens.dart';

/// Descriptor for a single guided walkthrough step.
class WalkthroughStep {
  const WalkthroughStep({
    required this.id,
    required this.tabIndex,
    required this.eyebrow,
    required this.title,
    required this.description,
    required this.icon,
    this.examples = const [],
    this.anchorBottom = true,
    this.actionLabel,
  });

  final String id;

  /// Underlying shell tab to display behind the walkthrough (`0..3`).
  final int tabIndex;
  final String eyebrow;
  final String title;
  final String description;
  final IconData icon;
  final List<(String label, String sample)> examples;
  final bool anchorBottom;
  final String? actionLabel;
}

/// Industry-standard guided product walkthrough across all pages of Anjaneya.
///
/// Supports skipping the current step (`Skip step`) or exiting the entire tour
/// (`Skip tour`) at any point, while switching the real underlying tabs so the
/// user sees each screen in context.
class AppWalkthroughOverlay extends StatefulWidget {
  const AppWalkthroughOverlay({
    super.key,
    required this.onSelectTab,
    required this.onOpenSettings,
    required this.onOpenProfile,
    required this.onFinish,
  });

  final ValueChanged<int> onSelectTab;
  final VoidCallback onOpenSettings;
  final VoidCallback onOpenProfile;
  final VoidCallback onFinish;

  static const List<WalkthroughStep> steps = [
    WalkthroughStep(
      id: 'home',
      tabIndex: 0,
      eyebrow: 'HOME',
      title: 'Your Daily Overview',
      description:
          'See today’s workout volume, calories, protein rings, and 7-day rhythm in one place. Swipe left or right anytime to switch tabs.',
      icon: Icons.home_outlined,
      anchorBottom: true,
    ),
    WalkthroughStep(
      id: 'api_keys',
      tabIndex: 0,
      eyebrow: 'SETUP · SETTINGS',
      title: 'Add Your API Key',
      description:
          'Tap the gear icon on Home to add your Google Gemini API key — one single key powers both voice transcription and meal macros (with optional Groq backup). All keys stay privately on your phone.',
      icon: Icons.key_outlined,
      anchorBottom: false,
      actionLabel: 'Open Settings',
    ),
    WalkthroughStep(
      id: 'voice_log',
      tabIndex: 0,
      eyebrow: 'LOG & REST',
      title: 'Speak Using Simple Templates',
      description:
          'Tap the gold mic button in the center dock, hold to speak, and use quick 75s / 100s rest timers. Follow these short templates:',
      icon: Icons.mic_none_rounded,
      examples: [
        ('WORKOUT', 'Bench press set 1 60 kg 8 reps'),
        ('BODYWEIGHT', 'Squat set 1 bodyweight 20 reps'),
        ('MEAL', 'Lunch 150 g chicken breast and 2 chapati'),
      ],
      anchorBottom: true,
    ),
    WalkthroughStep(
      id: 'workouts',
      tabIndex: 1,
      eyebrow: 'WORKOUTS',
      title: 'Track Sets & 3D Muscle Focus',
      description:
          'Review sets by date, tap any set to edit, or add exercises manually. Tap the floating 3D figure to see which muscles you trained.',
      icon: Icons.fitness_center_rounded,
      anchorBottom: true,
    ),
    WalkthroughStep(
      id: 'meals',
      tabIndex: 2,
      eyebrow: 'MEALS & MACROS',
      title: 'Monitor Daily Nutrition',
      description:
          'Track calories, protein, carbs, and fat across Breakfast, Lunch, Snacks, and Dinner. Use the week strip to check previous days.',
      icon: Icons.restaurant_outlined,
      anchorBottom: true,
    ),
    WalkthroughStep(
      id: 'staples',
      tabIndex: 3,
      eyebrow: 'PERSONAL STAPLES',
      title: 'Save Repeat Meals Once',
      description:
          'Store meals you eat often—like "my protein shake". Saying the name logs it instantly with exact macros, without listing ingredients.',
      icon: Icons.inventory_2_outlined,
      anchorBottom: true,
    ),
    WalkthroughStep(
      id: 'profile',
      tabIndex: 0,
      eyebrow: 'PROFILE & GROWTH',
      title: 'Streaks, Heatmap & Weight',
      description:
          'Tap your avatar at the top-right of Home to view your GitHub-style activity heatmap, purple rest days that protect your streak, and weekly weight chart.',
      icon: Icons.person_outline_rounded,
      anchorBottom: false,
      actionLabel: 'Open Profile',
    ),
  ];

  @override
  State<AppWalkthroughOverlay> createState() => _AppWalkthroughOverlayState();
}

class _AppWalkthroughOverlayState extends State<AppWalkthroughOverlay> {
  int _index = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        widget.onSelectTab(AppWalkthroughOverlay.steps.first.tabIndex);
      }
    });
  }

  void _goToStep(int nextIndex) {
    if (nextIndex >= AppWalkthroughOverlay.steps.length) {
      widget.onFinish();
      return;
    }
    setState(() => _index = nextIndex);
    widget.onSelectTab(AppWalkthroughOverlay.steps[nextIndex].tabIndex);
  }

  @override
  Widget build(BuildContext context) {
    final step = AppWalkthroughOverlay.steps[_index];
    final total = AppWalkthroughOverlay.steps.length;
    final isLast = _index == total - 1;

    return Positioned.fill(
      child: Material(
        color: Colors.transparent,
        child: Stack(
          children: [
            // Subtle dim scrim keeping the live screen behind clearly readable
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () {}, // Prevent accidental background taps during tour
              child: Container(
                color: Colors.black.withValues(alpha: 0.68),
              ),
            ),
            SafeArea(
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  AnjaneyaSpace.lg,
                  step.anchorBottom ? AnjaneyaSpace.lg : 76,
                  AnjaneyaSpace.lg,
                  step.anchorBottom ? 96 : AnjaneyaSpace.lg,
                ),
                child: Align(
                  alignment: step.anchorBottom
                      ? Alignment.bottomCenter
                      : Alignment.topCenter,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(AnjaneyaRadius.lg),
                    child: BackdropFilter(
                      filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
                      child: AnimatedSwitcher(
                        duration: const Duration(milliseconds: 220),
                        switchInCurve: Curves.easeOutCubic,
                        switchOutCurve: Curves.easeInCubic,
                        child: Container(
                          key: ValueKey(step.id),
                          width: double.infinity,
                          padding: const EdgeInsets.all(AnjaneyaSpace.lg),
                          decoration: BoxDecoration(
                            color: AnjaneyaColors.surfaceElevated
                                .withValues(alpha: 0.94),
                            borderRadius:
                                BorderRadius.circular(AnjaneyaRadius.lg),
                            border: Border.all(
                              color:
                                  AnjaneyaColors.accent.withValues(alpha: 0.35),
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.45),
                                blurRadius: 28,
                                offset: const Offset(0, 12),
                              ),
                            ],
                          ),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // Top bar: Step counter + Skip tour
                              Row(
                                children: [
                                  Container(
                                    width: 30,
                                    height: 30,
                                    decoration: const BoxDecoration(
                                      color: AnjaneyaColors.accentTint,
                                      shape: BoxShape.circle,
                                    ),
                                    child: Icon(
                                      step.icon,
                                      size: 16,
                                      color: AnjaneyaColors.accent,
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Text(
                                      '${step.eyebrow}  ·  ${_index + 1} / $total',
                                      style:
                                          AnjaneyaTypography.microLabel.copyWith(
                                        color: AnjaneyaColors.accent,
                                      ),
                                    ),
                                  ),
                                  TextButton(
                                    key: const Key('walkthrough_skip_tour'),
                                    style: TextButton.styleFrom(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 4,
                                      ),
                                      minimumSize: const Size(44, 32),
                                    ),
                                    onPressed: widget.onFinish,
                                    child: Text(
                                      'Skip tour',
                                      style: AnjaneyaTypography.bodyMuted
                                          .copyWith(
                                        fontSize: 12,
                                        color: AnjaneyaColors.textSecondary,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: AnjaneyaSpace.sm),

                              // Progress bar
                              Row(
                                children: List.generate(total, (i) {
                                  return Expanded(
                                    child: Container(
                                      height: 2.5,
                                      margin: EdgeInsets.only(
                                        right: i < total - 1 ? 4 : 0,
                                      ),
                                      decoration: BoxDecoration(
                                        color: i <= _index
                                            ? AnjaneyaColors.accent
                                            : AnjaneyaColors.trackMuted,
                                        borderRadius: BorderRadius.circular(2),
                                      ),
                                    ),
                                  );
                                }),
                              ),
                              const SizedBox(height: AnjaneyaSpace.md),

                              Text(
                                step.title,
                                style: AnjaneyaTypography.heroTitle.copyWith(
                                  fontSize: 18,
                                  letterSpacing: 0.2,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                step.description,
                                style: AnjaneyaTypography.bodyMuted.copyWith(
                                  fontSize: 13.5,
                                  color: AnjaneyaColors.textSecondary,
                                  height: 1.45,
                                ),
                              ),

                              if (step.examples.isNotEmpty) ...[
                                const SizedBox(height: AnjaneyaSpace.sm),
                                Container(
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                    color: AnjaneyaColors.background
                                        .withValues(alpha: 0.7),
                                    borderRadius: BorderRadius.circular(
                                      AnjaneyaRadius.sm,
                                    ),
                                    border: Border.all(
                                      color: AnjaneyaColors.hairline,
                                    ),
                                  ),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: step.examples.map((ex) {
                                      return Padding(
                                        padding: const EdgeInsets.symmetric(
                                          vertical: 3,
                                        ),
                                        child: Row(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            SizedBox(
                                              width: 78,
                                              child: Text(
                                                ex.$1,
                                                style: AnjaneyaTypography
                                                    .microLabel
                                                    .copyWith(
                                                  fontSize: 9.5,
                                                  color: AnjaneyaColors.accent,
                                                ),
                                              ),
                                            ),
                                            Expanded(
                                              child: Text(
                                                '"${ex.$2}"',
                                                style: AnjaneyaTypography.body
                                                    .copyWith(fontSize: 12.5),
                                              ),
                                            ),
                                          ],
                                        ),
                                      );
                                    }).toList(growable: false),
                                  ),
                                ),
                              ],

                              if (step.actionLabel != null) ...[
                                const SizedBox(height: AnjaneyaSpace.sm),
                                OutlinedButton.icon(
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: AnjaneyaColors.accent,
                                    side: BorderSide(
                                      color: AnjaneyaColors.accent
                                          .withValues(alpha: 0.5),
                                    ),
                                    shape: const StadiumBorder(),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 14,
                                      vertical: 8,
                                    ),
                                  ),
                                  onPressed: () {
                                    if (step.id == 'api_keys') {
                                      widget.onOpenSettings();
                                    } else if (step.id == 'profile') {
                                      widget.onFinish();
                                      widget.onOpenProfile();
                                    }
                                  },
                                  icon: Icon(step.icon, size: 15),
                                  label: Text(
                                    step.actionLabel!,
                                    style: const TextStyle(fontSize: 12.5),
                                  ),
                                ),
                              ],

                              const SizedBox(height: AnjaneyaSpace.md),
                              // Footer actions: Skip step | Next / Done
                              Row(
                                children: [
                                  if (!isLast)
                                    TextButton(
                                      key: const Key('walkthrough_skip_step'),
                                      style: TextButton.styleFrom(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 10,
                                          vertical: 8,
                                        ),
                                        minimumSize: const Size(44, 40),
                                      ),
                                      onPressed: () => _goToStep(_index + 1),
                                      child: const Text(
                                        'Skip step',
                                        style: TextStyle(
                                          color: AnjaneyaColors.textMuted,
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                    )
                                  else
                                    const SizedBox.shrink(),
                                  const Spacer(),
                                  ElevatedButton(
                                    key: const Key('walkthrough_next'),
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor:
                                          AnjaneyaColors.primaryButtonBg,
                                      foregroundColor:
                                          AnjaneyaColors.primaryButtonFg,
                                      elevation: 0,
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 20,
                                        vertical: 11,
                                      ),
                                      shape: const StadiumBorder(),
                                    ),
                                    onPressed: () => _goToStep(_index + 1),
                                    child: Text(
                                      isLast ? 'Done' : 'Next',
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w600,
                                        fontSize: 13.5,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
