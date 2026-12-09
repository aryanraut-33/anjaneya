import 'package:material_ui/material_ui.dart';

import '../../core/database/app_database.dart';
import '../../core/services/app_controller.dart';
import '../../core/theme/anjaneya_tokens.dart';
import '../../core/theme/anjaneya_widgets.dart';
import '../../core/theme/date_formatters.dart';
import '../workouts/history_calendar_sheet.dart';
import 'edit_meal_entry_sheet.dart';

/// Locked Figma `Anjaneya — Meals & Macros` screen (`03-meals-macros.png`).
///
/// Uses strictly deterministic Dart/SQL [MacroTotals] aggregation (never LLM
/// arithmetic) across Breakfast, Lunch, Snacks, and Dinner.
class MealsScreen extends StatelessWidget {
  const MealsScreen({
    super.key,
    required this.onOpenLogAndRest,
  });

  final VoidCallback onOpenLogAndRest;

  static const List<({String key, String title})> _mealSlots = [
    (key: 'breakfast', title: 'BREAKFAST'),
    (key: 'lunch', title: 'LUNCH'),
    (key: 'snacks', title: 'SNACKS'),
    (key: 'dinner', title: 'DINNER'),
  ];

  @override
  Widget build(BuildContext context) {
    final controller = AppScope.of(context);
    final selectedDate = controller.selectedDate;
    final dateKey = controller.selectedDateKey;
    final targets = controller.targets;

    return SafeArea(
      bottom: false,
      child: StreamBuilder<List<DietEntry>>(
        stream: controller.db.watchDietEntriesForDate(dateKey),
        builder: (context, snap) {
          final entries = snap.data ?? const <DietEntry>[];
          final totals = MacroTotals.fromEntries(entries);

          final proteinRatio = targets.proteinG <= 0
              ? 0.0
              : (totals.proteinG / targets.proteinG).clamp(0.0, 1.0);
          final kcalRatio = targets.kcal <= 0
              ? 0.0
              : (totals.kcal / targets.kcal).clamp(0.0, 1.0);
          final overallPct =
              (((proteinRatio + kcalRatio) / 2.0) * 100).round();

          final grouped = <String, List<DietEntry>>{
            for (final slot in _mealSlots) slot.key: [],
          };
          for (final e in entries) {
            final normalized = e.mealSlot.toLowerCase();
            final bucket = grouped.containsKey(normalized) ? normalized : 'snacks';
            grouped[bucket]!.add(e);
          }

          return ListView(
            padding: const EdgeInsets.fromLTRB(
              AnjaneyaSpace.lg,
              AnjaneyaSpace.sm,
              AnjaneyaSpace.lg,
              124,
            ),
            children: [
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'MEALS & MACROS',
                      style: AnjaneyaTypography.displayTitle,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  IconButton(
                    tooltip: 'Previous day',
                    onPressed: () => controller.stepSelectedDate(-1),
                    icon: const Icon(
                      Icons.chevron_left,
                      size: 20,
                      color: AnjaneyaColors.textSecondary,
                    ),
                  ),
                  InkWell(
                    onTap: () => showHistoryCalendarSheet(context),
                    borderRadius: BorderRadius.circular(AnjaneyaRadius.sm),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 4,
                        vertical: 6,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            AnjaneyaFormatters.shortMonthDay(selectedDate),
                            style: AnjaneyaTypography.body.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const Icon(
                            Icons.keyboard_arrow_down,
                            size: 16,
                            color: AnjaneyaColors.textMuted,
                          ),
                        ],
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Next day',
                    onPressed: () => controller.stepSelectedDate(1),
                    icon: const Icon(
                      Icons.chevron_right,
                      size: 20,
                      color: AnjaneyaColors.textSecondary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AnjaneyaSpace.xs),
              Align(
                alignment: Alignment.centerRight,
                child: Text(
                  '${AnjaneyaFormatters.wholeWithCommas(totals.kcal)} kcal',
                  style: AnjaneyaTypography.metricValue.copyWith(fontSize: 18),
                ),
              ),
              const SizedBox(height: AnjaneyaSpace.sm),
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  DualArcRing(
                    outerProgress: proteinRatio,
                    innerProgress: kcalRatio,
                    centerLabel: '$overallPct%',
                    size: 108,
                  ),
                  const SizedBox(width: AnjaneyaSpace.lg),
                  Expanded(
                    child: Column(
                      children: [
                        MacroProgressBar(
                          label: 'PROTEIN',
                          currentGrams: totals.proteinG,
                          targetGrams: targets.proteinG,
                          barColor: AnjaneyaColors.accent,
                        ),
                        const SizedBox(height: AnjaneyaSpace.sm),
                        MacroProgressBar(
                          label: 'CARBS',
                          currentGrams: totals.carbsG,
                          targetGrams: targets.carbsG,
                          barColor: AnjaneyaColors.textPrimary,
                        ),
                        const SizedBox(height: AnjaneyaSpace.sm),
                        MacroProgressBar(
                          label: 'FAT',
                          currentGrams: totals.fatG,
                          targetGrams: targets.fatG,
                          barColor: AnjaneyaColors.ringSecondary,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AnjaneyaSpace.xl),
              for (final slot in _mealSlots) ...[
                _MealSlotSection(
                  title: slot.title,
                  entries: grouped[slot.key] ?? const <DietEntry>[],
                ),
                const SizedBox(height: AnjaneyaSpace.lg),
              ],
              if (entries.isEmpty)
                Center(
                  child: AnjaneyaSecondaryPillButton(
                    label: 'Dictate a Meal',
                    onPressed: onOpenLogAndRest,
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

class _MealSlotSection extends StatelessWidget {
  const _MealSlotSection({
    required this.title,
    required this.entries,
  });

  final String title;
  final List<DietEntry> entries;

  @override
  Widget build(BuildContext context) {
    final slotTotals = MacroTotals.fromEntries(entries);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(
            horizontal: AnjaneyaSpace.md,
            vertical: 14,
          ),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AnjaneyaRadius.md),
            border: Border.all(color: AnjaneyaColors.hairline),
            gradient: const LinearGradient(
              begin: Alignment.centerLeft,
              end: Alignment.centerRight,
              colors: [
                Color(0xFF14151A),
                Color(0xFF1B1915),
              ],
            ),
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  style: AnjaneyaTypography.sectionTitle.copyWith(
                    letterSpacing: 0.9,
                    fontSize: 19,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: AnjaneyaSpace.xs),
              Text(
                '${AnjaneyaFormatters.wholeWithCommas(slotTotals.kcal)} kcal  ·  '
                '${AnjaneyaFormatters.compactNumber(slotTotals.proteinG)}g P',
                style: AnjaneyaTypography.metricValue.copyWith(
                  fontSize: 13.5,
                  color: AnjaneyaColors.accent,
                ),
              ),
            ],
          ),
        ),
        if (entries.isEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 10, left: 4),
            child: Text(
              'No items logged',
              style: AnjaneyaTypography.bodyMuted.copyWith(fontSize: 12.5),
            ),
          )
        else
          for (var i = 0; i < entries.length; i++) ...[
            InkWell(
              onTap: () => showEditMealEntrySheet(context, entry: entries[i]),
              borderRadius: BorderRadius.circular(AnjaneyaRadius.sm),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 2),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(
                        '${entries[i].itemName} · ${entries[i].quantityLabel}',
                        style: AnjaneyaTypography.body.copyWith(fontSize: 14),
                      ),
                    ),
                    const SizedBox(width: AnjaneyaSpace.sm),
                    Text(
                      '${entries[i].kcal.round()} kcal / '
                      '${entries[i].proteinG.round()}P '
                      '${entries[i].carbsG.round()}C '
                      '${entries[i].fatG.round()}F',
                      style: AnjaneyaTypography.bodyMuted.copyWith(
                        fontSize: 12.5,
                        color: AnjaneyaColors.textSecondary,
                        fontFeatures: AnjaneyaTypography.tabular,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            if (i < entries.length - 1)
              const Divider(color: AnjaneyaColors.hairline, height: 1),
          ],
      ],
    );
  }
}
