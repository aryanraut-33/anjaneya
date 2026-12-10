import 'package:material_ui/material_ui.dart';

import '../../core/database/app_database.dart';
import '../../core/services/app_controller.dart';
import '../../core/theme/anjaneya_tokens.dart';
import '../../core/theme/anjaneya_widgets.dart';
import '../../core/theme/date_formatters.dart';
import '../workouts/history_calendar_sheet.dart';
import 'edit_meal_entry_sheet.dart';

/// Locked Figma `Anjaneya — Meals & Macros` screen (`03-meals-macros.png`)
/// with real food photography banners and manual meal logging.
class MealsScreen extends StatelessWidget {
  const MealsScreen({
    super.key,
    required this.onOpenLogAndRest,
  });

  final VoidCallback onOpenLogAndRest;

  static const List<({String key, String title, String asset})> _mealSlots = [
    (
      key: 'breakfast',
      title: 'BREAKFAST',
      asset: 'assets/images/meal-breakfast.jpg',
    ),
    (
      key: 'lunch',
      title: 'LUNCH',
      asset: 'assets/images/meal-lunch.jpg',
    ),
    (
      key: 'snacks',
      title: 'SNACKS',
      asset: 'assets/images/meal-snacks.jpg',
    ),
    (
      key: 'dinner',
      title: 'DINNER',
      asset: 'assets/images/meal-dinner.jpg',
    ),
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
            final bucket =
                grouped.containsKey(normalized) ? normalized : 'snacks';
            grouped[bucket]!.add(e);
          }

          return StreamBuilder<List<PersonalStapleRecord>>(
            stream: controller.db.watchPersonalStaples(),
            builder: (context, stapleSnap) {
              final stapleNames = {
                for (final s
                    in stapleSnap.data ?? const <PersonalStapleRecord>[])
                  s.canonicalName.trim().toLowerCase(),
              };
              return ListView(
                padding: const EdgeInsets.fromLTRB(
                  AnjaneyaSpace.lg,
                  AnjaneyaSpace.sm,
                  AnjaneyaSpace.lg,
                  AnjaneyaSpace.xl,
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
                    visualDensity: VisualDensity.compact,
                    onPressed: () => controller.stepSelectedDate(-1),
                    icon: const Icon(
                      Icons.chevron_left,
                      size: 19,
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
                              fontWeight: FontWeight.w500,
                              fontSize: 13.5,
                            ),
                          ),
                          const Icon(
                            Icons.keyboard_arrow_down,
                            size: 15,
                            color: AnjaneyaColors.textMuted,
                          ),
                        ],
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Next day',
                    visualDensity: VisualDensity.compact,
                    onPressed: () => controller.stepSelectedDate(1),
                    icon: const Icon(
                      Icons.chevron_right,
                      size: 19,
                      color: AnjaneyaColors.textSecondary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AnjaneyaSpace.xs),
              Row(
                children: [
                  InkWell(
                    onTap: () => showAddMealEntrySheet(context),
                    borderRadius: BorderRadius.circular(AnjaneyaRadius.pill),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 2,
                        vertical: 4,
                      ),
                      child: Text(
                        '+ Add Meal',
                        style: AnjaneyaTypography.microLabel.copyWith(
                          color: AnjaneyaColors.accent,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ),
                  ),
                  const Spacer(),
                  Text(
                    '${AnjaneyaFormatters.wholeWithCommas(totals.kcal)} kcal',
                    style: AnjaneyaTypography.metricValue.copyWith(
                      fontSize: 16.5,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AnjaneyaSpace.sm),
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  DualArcRing(
                    outerProgress: proteinRatio,
                    innerProgress: kcalRatio,
                    centerLabel: '$overallPct%',
                    size: 102,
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
                  slotKey: slot.key,
                  title: slot.title,
                  imageAsset: slot.asset,
                  entries: grouped[slot.key] ?? const <DietEntry>[],
                  stapleNames: stapleNames,
                ),
                const SizedBox(height: AnjaneyaSpace.lg),
              ],
            ],
          );
            },
          );
        },
      ),
    );
  }
}

class _MealSlotSection extends StatelessWidget {
  const _MealSlotSection({
    required this.slotKey,
    required this.title,
    required this.imageAsset,
    required this.entries,
    required this.stapleNames,
  });

  final String slotKey;
  final String title;
  final String imageAsset;
  final List<DietEntry> entries;
  final Set<String> stapleNames;

  String _entryDisplayTitle(DietEntry entry) {
    final isStaple =
        stapleNames.contains(entry.itemName.trim().toLowerCase()) ||
            entry.quantityLabel.contains(',');
    if (!isStaple) {
      return '${entry.itemName} · ${entry.quantityLabel}';
    }
    final multMatch = RegExp(r'^(\d+(?:\.\d+)?)\s*×\s*').firstMatch(
      entry.quantityLabel.trim(),
    );
    if (multMatch != null) {
      return '${multMatch.group(1)}× ${entry.itemName}';
    }
    return entry.itemName;
  }

  @override
  Widget build(BuildContext context) {
    final slotTotals = MacroTotals.fromEntries(entries);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AnjaneyaImageBanner(
          imageAsset: imageAsset,
          child: Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  style: AnjaneyaTypography.heroTitle.copyWith(
                    fontSize: 16.5,
                    letterSpacing: 1.2,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: AnjaneyaSpace.xs),
              Text(
                '${AnjaneyaFormatters.wholeWithCommas(slotTotals.kcal)} kcal  ·  '
                '${AnjaneyaFormatters.compactNumber(slotTotals.proteinG)}g P',
                style: AnjaneyaTypography.metricValue.copyWith(
                  fontSize: 12.5,
                  color: AnjaneyaColors.accent,
                ),
              ),
              const SizedBox(width: 8),
              InkWell(
                onTap: () => showAddMealEntrySheet(
                  context,
                  initialSlot: slotKey,
                ),
                borderRadius: BorderRadius.circular(AnjaneyaRadius.pill),
                child: const Padding(
                  padding: EdgeInsets.all(4),
                  child: Icon(
                    Icons.add,
                    size: 18,
                    color: AnjaneyaColors.textSecondary,
                  ),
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
              style: AnjaneyaTypography.bodyMuted.copyWith(
                fontSize: 12,
                color: AnjaneyaColors.textSubtle,
              ),
            ),
          )
        else
          for (var i = 0; i < entries.length; i++) ...[
            InkWell(
              onTap: () => showEditMealEntrySheet(context, entry: entries[i]),
              borderRadius: BorderRadius.circular(AnjaneyaRadius.sm),
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(vertical: 11, horizontal: 2),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(
                        _entryDisplayTitle(entries[i]),
                        style: AnjaneyaTypography.body.copyWith(fontSize: 13.5),
                      ),
                    ),
                    const SizedBox(width: AnjaneyaSpace.sm),
                    Text(
                      '${entries[i].kcal.round()} kcal / '
                      '${entries[i].proteinG.round()}P '
                      '${entries[i].carbsG.round()}C '
                      '${entries[i].fatG.round()}F',
                      style: AnjaneyaTypography.bodyMuted.copyWith(
                        fontSize: 12,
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
