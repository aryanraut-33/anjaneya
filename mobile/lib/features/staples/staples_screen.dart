import 'package:material_ui/material_ui.dart';

import '../../core/database/app_database.dart';
import '../../core/services/app_controller.dart';
import '../../core/theme/anjaneya_tokens.dart';
import '../../core/theme/anjaneya_widgets.dart';
import '../../core/theme/date_formatters.dart';
import 'add_edit_staple_sheet.dart';

/// Locked Figma `Anjaneya — Personal Staples` screen (`04-personal-staples.png`, `FR-11`).
///
/// Every staple saved here is automatically injected into `GemmaExtractionService`
/// so speaking e.g. "my protein shake" expands to exact user-defined macros.
class StaplesScreen extends StatelessWidget {
  const StaplesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = AppScope.of(context);
    return SafeArea(
      bottom: false,
      child: StreamBuilder<List<PersonalStapleRecord>>(
        stream: controller.db.watchPersonalStaples(),
        builder: (context, snap) {
          final staples = snap.data ?? const <PersonalStapleRecord>[];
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
                      'PERSONAL STAPLES',
                      style: AnjaneyaTypography.displayTitle,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: AnjaneyaSpace.sm),
                  AnjaneyaPrimaryPillButton(
                    label: '+ Add',
                    padding: const EdgeInsets.symmetric(
                      horizontal: 18,
                      vertical: 10,
                    ),
                    onPressed: () => showAddEditStapleSheet(context),
                  ),
                ],
              ),
              const SizedBox(height: AnjaneyaSpace.sm),
              const Text(
                'Saved voice recipes auto-fill exact macros whenever spoken.',
                style: AnjaneyaTypography.bodyMuted,
              ),
              const SizedBox(height: AnjaneyaSpace.lg),
              if (staples.isEmpty)
                AnjaneyaCard(
                  padding: const EdgeInsets.all(AnjaneyaSpace.lg),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'No personal staples yet',
                        style: AnjaneyaTypography.sectionTitle,
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        'Add frequent meals like "my protein shake" or "home chapati" so Gemma 4 E2B uses your exact recipe macros.',
                        style: AnjaneyaTypography.bodyMuted,
                      ),
                      const SizedBox(height: AnjaneyaSpace.md),
                      AnjaneyaPrimaryPillButton(
                        label: 'Add First Staple',
                        onPressed: () => showAddEditStapleSheet(context),
                      ),
                    ],
                  ),
                )
              else
                AnjaneyaCard(
                  padding: EdgeInsets.zero,
                  radius: AnjaneyaRadius.lg,
                  child: Column(
                    children: [
                      for (var i = 0; i < staples.length; i++) ...[
                        _StapleTile(
                          staple: staples[i],
                          highlightTitle: i == 0,
                          onEdit: () => showAddEditStapleSheet(
                            context,
                            existing: staples[i],
                          ),
                        ),
                        if (i < staples.length - 1)
                          const Divider(
                            color: AnjaneyaColors.hairline,
                            height: 1,
                          ),
                      ],
                    ],
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

class _StapleTile extends StatelessWidget {
  const _StapleTile({
    required this.staple,
    required this.highlightTitle,
    required this.onEdit,
  });

  final PersonalStapleRecord staple;
  final bool highlightTitle;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onEdit,
      borderRadius: BorderRadius.circular(AnjaneyaRadius.lg),
      child: Padding(
        padding: const EdgeInsets.all(AnjaneyaSpace.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    staple.triggerPhrase,
                    style: AnjaneyaTypography.sectionTitle.copyWith(
                      color: highlightTitle
                          ? AnjaneyaColors.accent
                          : AnjaneyaColors.textPrimary,
                    ),
                  ),
                ),
                Text(
                  'Edit',
                  style: AnjaneyaTypography.bodyMuted.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              '${staple.canonicalName} · ${staple.defaultQuantity}',
              style: AnjaneyaTypography.bodyMuted,
            ),
            const SizedBox(height: AnjaneyaSpace.sm),
            Text(
              '${AnjaneyaFormatters.wholeWithCommas(staple.kcal)} kcal  ·  '
              '${AnjaneyaFormatters.compactNumber(staple.proteinG)}g P  ·  '
              '${AnjaneyaFormatters.compactNumber(staple.carbsG)}g C  ·  '
              '${AnjaneyaFormatters.compactNumber(staple.fatG)}g F',
              style: AnjaneyaTypography.metricValue.copyWith(fontSize: 13),
            ),
          ],
        ),
      ),
    );
  }
}
