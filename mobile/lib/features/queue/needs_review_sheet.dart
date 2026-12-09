import 'package:material_ui/material_ui.dart';

import '../../core/database/app_database.dart';
import '../../core/services/app_controller.dart';
import '../../core/theme/anjaneya_tokens.dart';
import '../../core/theme/anjaneya_widgets.dart';

/// Opens the `Needs Review` resolver bottom sheet (`FR-12`) so failed voice
/// parses can be retried with Gemma 4 E2B or manually saved without data loss.
Future<void> showNeedsReviewSheet(BuildContext context) {
  final controller = AppScope.of(context);
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AnjaneyaColors.surface,
    builder: (sheetCtx) => AppScope(
      controller: controller,
      child: const _NeedsReviewSheet(),
    ),
  );
}

class _NeedsReviewSheet extends StatelessWidget {
  const _NeedsReviewSheet();

  @override
  Widget build(BuildContext context) {
    final controller = AppScope.of(context);
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AnjaneyaSpace.lg,
          AnjaneyaSpace.sm,
          AnjaneyaSpace.lg,
          AnjaneyaSpace.lg,
        ),
        child: StreamBuilder<List<RawVoiceLog>>(
          stream: controller.db.watchNeedsReviewLogs(),
          builder: (context, snap) {
            final logs = snap.data ?? const <RawVoiceLog>[];
            return Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SheetDragHandle(),
                Row(
                  children: [
                    const Text(
                      'NEEDS REVIEW',
                      style: AnjaneyaTypography.displayTitle,
                    ),
                    const Spacer(),
                    IconButton(
                      tooltip: 'Close',
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(
                        Icons.close,
                        color: AnjaneyaColors.textSecondary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AnjaneyaSpace.xs),
                const Text(
                  'Raw transcripts are safely preserved offline. Retry with Gemma 4 E2B or dismiss.',
                  style: AnjaneyaTypography.bodyMuted,
                ),
                const SizedBox(height: AnjaneyaSpace.md),
                if (logs.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: AnjaneyaSpace.lg),
                    child: Center(
                      child: Text(
                        'All offline voice logs are resolved.',
                        style: AnjaneyaTypography.bodyMuted,
                      ),
                    ),
                  )
                else
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxHeight: 420),
                    child: ListView.separated(
                      shrinkWrap: true,
                      itemCount: logs.length,
                      separatorBuilder: (_, _) =>
                          const SizedBox(height: AnjaneyaSpace.sm),
                      itemBuilder: (context, index) {
                        final log = logs[index];
                        return AnjaneyaCard(
                          backgroundColor: AnjaneyaColors.background,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '"${log.rawTranscript}"',
                                style: AnjaneyaTypography.body,
                              ),
                              if (log.errorNote != null &&
                                  log.errorNote!.isNotEmpty) ...[
                                const SizedBox(height: 6),
                                Text(
                                  log.errorNote!,
                                  style: AnjaneyaTypography.bodyMuted.copyWith(
                                    fontSize: 12,
                                    color: AnjaneyaColors.accent,
                                  ),
                                ),
                              ],
                              const SizedBox(height: AnjaneyaSpace.sm),
                              Row(
                                children: [
                                  TextButton(
                                    onPressed: () =>
                                        controller.queue.retryNeedsReview(log.id),
                                    child: const Text(
                                      'Retry Gemma',
                                      style: TextStyle(
                                        color: AnjaneyaColors.accent,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                  const Spacer(),
                                  TextButton(
                                    onPressed: () =>
                                        controller.db.deleteVoiceLog(log.id),
                                    child: const Text(
                                      'Dismiss',
                                      style: TextStyle(
                                        color: AnjaneyaColors.textMuted,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}
