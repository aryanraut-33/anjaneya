import 'package:material_ui/material_ui.dart';

import '../../core/services/app_controller.dart';
import '../../core/theme/anjaneya_tokens.dart';
import '../../core/theme/date_formatters.dart';
import '../capture/log_and_rest_screen.dart';
import '../home/home_screen.dart';
import '../meals/meals_screen.dart';
import '../queue/needs_review_sheet.dart';
import '../settings/settings_screen.dart';
import '../staples/staples_screen.dart';
import '../timer/rest_timer_controller.dart';
import '../workouts/workouts_screen.dart';

/// Root navigation shell implementing the locked Figma floating capsule dock:
/// `Home` · `Workouts` · centered burnished-gold `LOG` Mic puck · `Meals` · `Staples`.
///
/// Active tabs use burnished-gold icon + label with zero background pill behind them.
class AnjaneyaShell extends StatelessWidget {
  const AnjaneyaShell({super.key});

  void _openLogAndRest(BuildContext context) {
    final controller = AppScope.of(context);
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => AppScope(
          controller: controller,
          child: LogAndRestScreen(
            onOpenNeedsReview: () => showNeedsReviewSheet(context),
          ),
        ),
      ),
    );
  }

  void _openSettings(BuildContext context) {
    final controller = AppScope.of(context);
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => AppScope(
          controller: controller,
          child: const SettingsScreen(),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final controller = AppScope.of(context);
    final activeTab = controller.activeTabIndex;
    final timer = controller.restTimer;

    return Scaffold(
      backgroundColor: AnjaneyaColors.background,
      body: Stack(
        children: [
          IndexedStack(
            index: activeTab,
            children: [
              HomeScreen(
                onOpenSettings: () => _openSettings(context),
                onOpenLogAndRest: () => _openLogAndRest(context),
                onOpenWorkouts: () => controller.setActiveTab(1),
                onOpenNeedsReview: () => showNeedsReviewSheet(context),
              ),
              WorkoutsScreen(
                onOpenLogAndRest: () => _openLogAndRest(context),
              ),
              MealsScreen(
                onOpenLogAndRest: () => _openLogAndRest(context),
              ),
              const StaplesScreen(),
            ],
          ),
          // Compact active rest timer pill when user switches tabs mid-rest
          if (timer.isRunning || timer.isAlarmRinging)
            Positioned(
              left: AnjaneyaSpace.lg,
              right: AnjaneyaSpace.lg,
              bottom: 102,
              child: SafeArea(
                top: false,
                child: Center(
                  child: _ActiveTimerFloatingPill(
                    timer: timer,
                    onTap: () => _openLogAndRest(context),
                  ),
                ),
              ),
            ),
          // Floating capsule bottom navigation dock
          Positioned(
            left: AnjaneyaSpace.md,
            right: AnjaneyaSpace.md,
            bottom: AnjaneyaSpace.md,
            child: SafeArea(
              top: false,
              child: _FloatingCapsuleDock(
                activeTab: activeTab,
                onSelectTab: controller.setActiveTab,
                onOpenLogAndRest: () => _openLogAndRest(context),
              ),
            ),
          ),
        ],
      ),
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

    return InkWell(
      onTap: isAlarm ? () => timer.stopAlarm() : onTap,
      borderRadius: BorderRadius.circular(AnjaneyaRadius.pill),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: isAlarm ? AnjaneyaColors.accent : AnjaneyaColors.surfaceElevated,
          borderRadius: BorderRadius.circular(AnjaneyaRadius.pill),
          border: Border.all(color: AnjaneyaColors.accent),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              isAlarm ? Icons.notifications_active : Icons.timer_outlined,
              size: 16,
              color: isAlarm ? AnjaneyaColors.onAccent : AnjaneyaColors.accent,
            ),
            const SizedBox(width: 8),
            Text(
              text,
              style: AnjaneyaTypography.microLabel.copyWith(
                color:
                    isAlarm ? AnjaneyaColors.onAccent : AnjaneyaColors.textPrimary,
                fontFeatures: AnjaneyaTypography.tabular,
              ),
            ),
          ],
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
    return Container(
      height: 74,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
        color: AnjaneyaColors.dockSurface,
        borderRadius: BorderRadius.circular(AnjaneyaRadius.pill),
        border: Border.all(color: AnjaneyaColors.hairline, width: 1),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.45),
            blurRadius: 20,
            offset: const Offset(0, 8),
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
        height: 56,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(selected ? activeIcon : icon, size: 22, color: color),
            const SizedBox(height: 4),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 10.5,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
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
          width: 60,
          height: 60,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: AnjaneyaColors.accent,
            border: Border.all(
              color: AnjaneyaColors.background,
              width: 2.5,
            ),
            boxShadow: [
              BoxShadow(
                color: AnjaneyaColors.accent.withValues(alpha: 0.25),
                blurRadius: 12,
                spreadRadius: 1,
              ),
            ],
          ),
          child: const Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.mic_rounded,
                size: 20,
                color: AnjaneyaColors.onAccent,
              ),
              SizedBox(height: 1),
              Text(
                'LOG',
                style: TextStyle(
                  fontSize: 9.5,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.6,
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
