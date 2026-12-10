import 'package:material_ui/material_ui.dart';

import '../../core/services/app_controller.dart';
import '../../core/theme/anjaneya_tokens.dart';
import '../../core/theme/anjaneya_widgets.dart';

/// Opens a clean bottom sheet for logging weekly volatile body metrics
/// (current weight, optional body fat %, optional note).
Future<bool> showWeeklyCheckInSheet(BuildContext context) async {
  final controller = AppScope.of(context);
  final profile = controller.userProfile;

  final weightCtrl = TextEditingController(
    text: profile != null ? profile.currentWeightKg.toStringAsFixed(1) : '',
  );
  final bodyFatCtrl = TextEditingController(
    text: profile?.bodyFatPct != null
        ? profile!.bodyFatPct!.toStringAsFixed(1)
        : '',
  );
  final noteCtrl = TextEditingController();
  String? errorText;

  final saved = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AnjaneyaColors.surfaceElevated,
    builder: (sheetCtx) {
      return StatefulBuilder(
        builder: (ctx, setModalState) {
          final bottomInset = MediaQuery.of(ctx).viewInsets.bottom;
          return Padding(
            padding: EdgeInsets.fromLTRB(
              AnjaneyaSpace.lg,
              AnjaneyaSpace.md,
              AnjaneyaSpace.lg,
              AnjaneyaSpace.lg + bottomInset,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 36,
                    height: 4,
                    decoration: BoxDecoration(
                      color: AnjaneyaColors.border,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: AnjaneyaSpace.md),
                Text(
                  'WEEKLY CHECK-IN',
                  style: AnjaneyaTypography.microLabel.copyWith(
                    color: AnjaneyaColors.accent,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Log Body Metrics',
                  style: AnjaneyaTypography.heroTitle,
                ),
                const SizedBox(height: 4),
                const Text(
                  'Update your weight to track your progression graph over time.',
                  style: AnjaneyaTypography.bodyMuted,
                ),
                const SizedBox(height: AnjaneyaSpace.md),
                if (errorText != null) ...[
                  Text(
                    errorText!,
                    style: AnjaneyaTypography.body.copyWith(
                      color: AnjaneyaColors.danger,
                      fontSize: 12.5,
                    ),
                  ),
                  const SizedBox(height: AnjaneyaSpace.xs),
                ],
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'WEIGHT',
                            style: AnjaneyaTypography.microLabel,
                          ),
                          const SizedBox(height: 6),
                          TextField(
                            key: const Key('checkin_weight_field'),
                            controller: weightCtrl,
                            autofocus: true,
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                            style: AnjaneyaTypography.metricValue,
                            decoration: const InputDecoration(
                              hintText: '74.2',
                              suffixText: 'kg',
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: AnjaneyaSpace.sm),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'BODY FAT (OPT)',
                            style: AnjaneyaTypography.microLabel,
                          ),
                          const SizedBox(height: 6),
                          TextField(
                            key: const Key('checkin_bodyfat_field'),
                            controller: bodyFatCtrl,
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                            style: AnjaneyaTypography.metricValue,
                            decoration: const InputDecoration(
                              hintText: '16.0',
                              suffixText: '%',
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AnjaneyaSpace.md),
                const Text(
                  'NOTE (OPTIONAL)',
                  style: AnjaneyaTypography.microLabel,
                ),
                const SizedBox(height: 6),
                TextField(
                  controller: noteCtrl,
                  style: AnjaneyaTypography.body,
                  decoration: const InputDecoration(
                    hintText: 'e.g. Morning fasted weigh-in',
                  ),
                ),
                const SizedBox(height: AnjaneyaSpace.lg),
                SizedBox(
                  width: double.infinity,
                  child: AnjaneyaPrimaryPillButton(
                    label: 'Save Check-In',
                    onPressed: () async {
                      final w = double.tryParse(weightCtrl.text.trim());
                      final bfRaw = bodyFatCtrl.text.trim();
                      final bf =
                          bfRaw.isEmpty ? null : double.tryParse(bfRaw);
                      if (w == null || w < 25 || w > 300) {
                        setModalState(
                          () => errorText = 'Enter a valid weight in kg.',
                        );
                        return;
                      }
                      if (bfRaw.isNotEmpty &&
                          (bf == null || bf < 3 || bf > 65)) {
                        setModalState(
                          () => errorText =
                              'Body fat % should be between 3 and 65.',
                        );
                        return;
                      }
                      await controller.logBodyCheckIn(
                        weightKg: w,
                        bodyFatPct: bf,
                        note: noteCtrl.text.trim(),
                      );
                      if (sheetCtx.mounted) {
                        Navigator.of(sheetCtx).pop(true);
                      }
                    },
                  ),
                ),
              ],
            ),
          );
        },
      );
    },
  );

  weightCtrl.dispose();
  bodyFatCtrl.dispose();
  noteCtrl.dispose();
  return saved ?? false;
}

/// Quiet, minimal weekly check-in reminder card displayed on Home and Profile
/// every 7 days since signup / last check-in.
class WeeklyCheckInBanner extends StatelessWidget {
  const WeeklyCheckInBanner({
    super.key,
    required this.onLogNow,
    this.onSnooze,
  });

  final VoidCallback onLogNow;
  final VoidCallback? onSnooze;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AnjaneyaSpace.md,
        vertical: 12,
      ),
      decoration: BoxDecoration(
        color: AnjaneyaColors.surface,
        borderRadius: BorderRadius.circular(AnjaneyaRadius.md),
        border: Border.all(
          color: AnjaneyaColors.accent.withValues(alpha: 0.45),
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: const BoxDecoration(
              color: AnjaneyaColors.accentTint,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.monitor_weight_outlined,
              size: 17,
              color: AnjaneyaColors.accent,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'WEEKLY CHECK-IN DUE',
                  style: AnjaneyaTypography.microLabel.copyWith(
                    color: AnjaneyaColors.accent,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Log your current weight to update your progress.',
                  style: AnjaneyaTypography.bodyMuted.copyWith(fontSize: 12),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          TextButton(
            style: TextButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              minimumSize: const Size(44, 36),
            ),
            onPressed: onLogNow,
            child: const Text(
              'Log',
              style: TextStyle(
                color: AnjaneyaColors.accent,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          if (onSnooze != null)
            IconButton(
              tooltip: 'Remind tomorrow',
              visualDensity: VisualDensity.compact,
              onPressed: onSnooze,
              icon: const Icon(
                Icons.close_rounded,
                size: 16,
                color: AnjaneyaColors.textMuted,
              ),
            ),
        ],
      ),
    );
  }
}
