import 'dart:async';
import 'dart:ui';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/services/app_controller.dart';
import '../../core/theme/anjaneya_tokens.dart';
import '../../core/theme/date_formatters.dart';
import '../capture/log_and_rest_screen.dart';
import '../home/home_screen.dart';
import '../meals/meals_screen.dart';
import '../profile/profile_screen.dart';
import '../settings/settings_screen.dart';
import '../staples/staples_screen.dart';
import '../timer/rest_timer_controller.dart';
import '../walkthrough/app_walkthrough_overlay.dart';
import '../workouts/workouts_screen.dart';

/// Smoothly damped 1-page-per-swipe physics with soft cushion edges.
class _FluidPageScrollPhysics extends PageScrollPhysics {
  const _FluidPageScrollPhysics({super.parent});

  @override
  _FluidPageScrollPhysics applyTo(ScrollPhysics? ancestor) {
    return _FluidPageScrollPhysics(
      parent: buildParent(ancestor) ?? const BouncingScrollPhysics(),
    );
  }

  @override
  SpringDescription get spring => const SpringDescription(
        mass: 1.0,
        stiffness: 165.0,
        damping: 24.5,
      );
}

/// Keeps each tab alive inside [PageView] so swiping between Home, Workouts,
/// Meals, and Staples stays 100% fluid without rebuilding streams or WebViews.
class _KeepAliveTab extends StatefulWidget {
  const _KeepAliveTab({required this.child});

  final Widget child;

  @override
  State<_KeepAliveTab> createState() => _KeepAliveTabState();
}

class _KeepAliveTabState extends State<_KeepAliveTab>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return widget.child;
  }
}

/// Root navigation shell with fluid depth-dissolve horizontal swipe navigation
/// and a frosted liquid-glass floating capsule dock:
/// `Home` · `Workouts` · centered burnished-gold `LOG` Mic puck · `Meals` · `Staples`.
class AnjaneyaShell extends StatefulWidget {
  const AnjaneyaShell({super.key});

  @override
  State<AnjaneyaShell> createState() => _AnjaneyaShellState();
}

class _AnjaneyaShellState extends State<AnjaneyaShell> {
  PageController? _pageController;
  bool _isAnimatingTab = false;
  bool _openingLogFromSwipe = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final controller = AppScope.of(context);
    _pageController ??= PageController(initialPage: controller.activeTabIndex);
  }

  @override
  void dispose() {
    _pageController?.dispose();
    super.dispose();
  }

  void _selectTab(AppController controller, int index) {
    controller.setActiveTab(index);
    final pc = _pageController;
    if (pc == null || !pc.hasClients) return;
    final current = pc.page?.round() ?? controller.activeTabIndex;
    if (current == index) return;

    _isAnimatingTab = true;
    unawaited(HapticFeedback.selectionClick());
    unawaited(
      pc
          .animateToPage(
            index,
            duration: const Duration(milliseconds: 340),
            curve: Curves.easeOutQuart,
          )
          .whenComplete(() => _isAnimatingTab = false),
    );
  }

  Widget _buildFluidPage(int index, Widget child) {
    final pc = _pageController;
    if (pc == null) return _KeepAliveTab(child: child);
    return _KeepAliveTab(
      child: AnimatedBuilder(
        animation: pc,
        child: child,
        builder: (context, pageChild) {
          final currentPage = pc.hasClients
              ? (pc.page ?? pc.initialPage.toDouble())
              : pc.initialPage.toDouble();
          final delta = (index - currentPage).clamp(-1.0, 1.0);
          final absDelta = delta.abs();
          final eased = Curves.easeOut.transform(absDelta);
          final scale = 1.0 - (eased * 0.045);
          final opacity = (1.0 - (eased * 0.42)).clamp(0.58, 1.0);
          final parallaxX = -delta * 16.0;

          return Opacity(
            opacity: opacity,
            child: Transform.translate(
              offset: Offset(parallaxX, 0),
              child: Transform.scale(
                scale: scale,
                alignment: Alignment.center,
                child: pageChild,
              ),
            ),
          );
        },
      ),
    );
  }

  Route<T> _liquidRoute<T>(Widget child) {
    return PageRouteBuilder<T>(
      transitionDuration: const Duration(milliseconds: 280),
      reverseTransitionDuration: const Duration(milliseconds: 220),
      pageBuilder: (_, _, _) => child,
      transitionsBuilder: (_, animation, _, page) {
        final curved = CurvedAnimation(
          parent: animation,
          curve: Curves.easeOutCubic,
          reverseCurve: Curves.easeInCubic,
        );
        return FadeTransition(
          opacity: curved,
          child: SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(0, 0.04),
              end: Offset.zero,
            ).animate(curved),
            child: page,
          ),
        );
      },
    );
  }

  Future<void> _openLogAndRest(BuildContext context) async {
    final controller = AppScope.of(context);
    final result = await Navigator.of(context).push<String?>(
      _liquidRoute(
        AppScope(
          controller: controller,
          child: const LogAndRestScreen(),
        ),
      ),
    );
    if (result == 'home' && mounted) {
      _selectTab(controller, 0);
    }
  }

  void _openSettings(
    BuildContext context, {
    bool promptApiKeySetup = false,
  }) {
    final controller = AppScope.of(context);
    Navigator.of(context).push(
      _liquidRoute(
        AppScope(
          controller: controller,
          child: SettingsScreen(promptApiKeySetup: promptApiKeySetup),
        ),
      ),
    );
  }

  void _openProfile(BuildContext context) {
    final controller = AppScope.of(context);
    Navigator.of(context).push(
      _liquidRoute(
        AppScope(
          controller: controller,
          child: ProfileScreen(
            onReplayWalkthrough: () => controller.restartWalkthrough(),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final controller = AppScope.of(context);
    final activeTab = controller.activeTabIndex;
    final timer = controller.restTimer;

    return Stack(
      children: [
        Scaffold(
          backgroundColor: AnjaneyaColors.background,
          body: Column(
            children: [
              Expanded(
                child: Stack(
                  children: [
                    NotificationListener<ScrollUpdateNotification>(
                      onNotification: (notification) {
                        if (activeTab == 0 &&
                            !_openingLogFromSwipe &&
                            notification.dragDetails != null &&
                            notification.metrics.pixels < -48.0) {
                          _openingLogFromSwipe = true;
                          _openLogAndRest(context).whenComplete(() {
                            if (mounted) {
                              _openingLogFromSwipe = false;
                            }
                          });
                        }
                        return false;
                      },
                      child: PageView(
                        controller: _pageController,
                        physics: const _FluidPageScrollPhysics(
                          parent: BouncingScrollPhysics(),
                        ),
                        onPageChanged: (index) {
                          if (!_isAnimatingTab) {
                            controller.setActiveTab(index);
                          }
                        },
                        children: [
                          _buildFluidPage(
                            0,
                            HomeScreen(
                              onOpenSettings: () => _openSettings(context),
                              onOpenProfile: () => _openProfile(context),
                              onOpenLogAndRest: () => _openLogAndRest(context),
                              onOpenWorkouts: () => _selectTab(controller, 1),
                            ),
                          ),
                          _buildFluidPage(
                            1,
                            WorkoutsScreen(
                              onOpenLogAndRest: () => _openLogAndRest(context),
                            ),
                          ),
                          _buildFluidPage(
                            2,
                            MealsScreen(
                              onOpenLogAndRest: () => _openLogAndRest(context),
                            ),
                          ),
                          _buildFluidPage(3, const StaplesScreen()),
                        ],
                      ),
                    ),
                    if (timer.isRunning || timer.isAlarmRinging)
                      Positioned(
                        left: AnjaneyaSpace.lg,
                        right: AnjaneyaSpace.lg,
                        bottom: 12,
                        child: Center(
                          child: _ActiveTimerFloatingPill(
                            timer: timer,
                            onTap: () => _openLogAndRest(context),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AnjaneyaSpace.md,
                    AnjaneyaSpace.xs,
                    AnjaneyaSpace.md,
                    AnjaneyaSpace.md,
                  ),
                  child: _FloatingCapsuleDock(
                    activeTab: activeTab,
                    onSelectTab: (index) => _selectTab(controller, index),
                    onOpenLogAndRest: () => _openLogAndRest(context),
                  ),
                ),
              ),
            ],
          ),
        ),
        if (controller.shouldShowWalkthrough)
          AppWalkthroughOverlay(
            onSelectTab: (index) => _selectTab(controller, index),
            onOpenSettings: () => _openSettings(context),
            onOpenProfile: () => _openProfile(context),
            onFinish: () {
              unawaited(controller.completeWalkthrough());
              _openSettings(context, promptApiKeySetup: true);
            },
          ),
      ],
    );
  }
}

class _ActiveTimerFloatingPill extends StatelessWidget {
  const _ActiveTimerFloatingPill({
    required this.timer,
    required this.onTap,
  });

  final RestTimerController timer;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isAlarm = timer.isAlarmRinging;
    final modeLabel = timer.activeMode?.displayLabel ?? 'REST';
    final text = isAlarm
        ? '$modeLabel COMPLETE · TAP TO SILENCE'
        : '$modeLabel · ${AnjaneyaFormatters.mmSs(timer.remainingSeconds)}';

    return ClipRRect(
      borderRadius: BorderRadius.circular(AnjaneyaRadius.pill),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
        child: InkWell(
          onTap: isAlarm ? () => timer.stopAlarm() : onTap,
          borderRadius: BorderRadius.circular(AnjaneyaRadius.pill),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: BoxDecoration(
              color: isAlarm
                  ? AnjaneyaColors.accent
                  : AnjaneyaColors.dockSurface,
              borderRadius: BorderRadius.circular(AnjaneyaRadius.pill),
              border: Border.all(
                color: isAlarm
                    ? AnjaneyaColors.accent
                    : AnjaneyaColors.accent.withValues(alpha: 0.6),
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  isAlarm ? Icons.notifications_active : Icons.timer_outlined,
                  size: 15,
                  color:
                      isAlarm ? AnjaneyaColors.onAccent : AnjaneyaColors.accent,
                ),
                const SizedBox(width: 8),
                Text(
                  text,
                  style: AnjaneyaTypography.microLabel.copyWith(
                    color: isAlarm
                        ? AnjaneyaColors.onAccent
                        : AnjaneyaColors.textPrimary,
                    fontFeatures: AnjaneyaTypography.tabular,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _FloatingCapsuleDock extends StatelessWidget {
  const _FloatingCapsuleDock({
    required this.activeTab,
    required this.onSelectTab,
    required this.onOpenLogAndRest,
  });

  final int activeTab;
  final ValueChanged<int> onSelectTab;
  final VoidCallback onOpenLogAndRest;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(AnjaneyaRadius.pill),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
        child: Container(
          height: 70,
          padding: const EdgeInsets.symmetric(horizontal: 10),
          decoration: BoxDecoration(
            color: AnjaneyaColors.dockSurface,
            borderRadius: BorderRadius.circular(AnjaneyaRadius.pill),
            border: Border.all(color: AnjaneyaColors.glassBorder, width: 0.9),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.50),
                blurRadius: 24,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: Row(
            children: [
              Expanded(
                child: _DockTabItem(
                  icon: Icons.home_outlined,
                  activeIcon: Icons.home_rounded,
                  label: 'Home',
                  selected: activeTab == 0,
                  onTap: () => onSelectTab(0),
                ),
              ),
              Expanded(
                child: _DockTabItem(
                  icon: Icons.fitness_center_outlined,
                  activeIcon: Icons.fitness_center_rounded,
                  label: 'Workouts',
                  selected: activeTab == 1,
                  onTap: () => onSelectTab(1),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6),
                child: _CenterLogPuck(onTap: onOpenLogAndRest),
              ),
              Expanded(
                child: _DockTabItem(
                  icon: Icons.restaurant_outlined,
                  activeIcon: Icons.restaurant_rounded,
                  label: 'Meals',
                  selected: activeTab == 2,
                  onTap: () => onSelectTab(2),
                ),
              ),
              Expanded(
                child: _DockTabItem(
                  icon: Icons.inventory_2_outlined,
                  activeIcon: Icons.inventory_2_rounded,
                  label: 'Staples',
                  selected: activeTab == 3,
                  onTap: () => onSelectTab(3),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DockTabItem extends StatelessWidget {
  const _DockTabItem({
    required this.icon,
    required this.activeIcon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final IconData activeIcon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = selected ? AnjaneyaColors.accent : AnjaneyaColors.textMuted;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AnjaneyaRadius.md),
      child: SizedBox(
        height: 54,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(selected ? activeIcon : icon, size: 20, color: color),
            const SizedBox(height: 3),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontFamily: AnjaneyaTypography.bodyFamily,
                fontSize: 10,
                fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CenterLogPuck extends StatelessWidget {
  const _CenterLogPuck({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Open Log and Rest',
      child: InkWell(
        onTap: onTap,
        customBorder: const CircleBorder(),
        child: Container(
          width: 56,
          height: 56,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: AnjaneyaColors.accent,
            border: Border.all(
              color: AnjaneyaColors.background.withValues(alpha: 0.75),
              width: 2,
            ),
            boxShadow: [
              BoxShadow(
                color: AnjaneyaColors.accent.withValues(alpha: 0.22),
                blurRadius: 14,
                spreadRadius: 0.5,
              ),
            ],
          ),
          child: const Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.mic_rounded,
                size: 19,
                color: AnjaneyaColors.onAccent,
              ),
              SizedBox(height: 1),
              Text(
                'LOG',
                style: TextStyle(
                  fontFamily: AnjaneyaTypography.displayFamily,
                  fontSize: 9,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.8,
                  color: AnjaneyaColors.onAccent,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
