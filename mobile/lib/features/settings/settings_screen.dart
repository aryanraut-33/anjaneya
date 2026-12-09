import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/database/app_database.dart';
import '../../core/services/app_controller.dart';
import '../../core/theme/anjaneya_tokens.dart';
import '../../core/theme/anjaneya_widgets.dart';
import '../../core/theme/date_formatters.dart';
import '../benchmark/benchmark_screen.dart';
import '../queue/extraction_queue_service.dart';
import '../queue/needs_review_sheet.dart';

/// Locked Figma `Device & Setup` adapted for Mobile-Only Offline MVP (`05-device-setup.png`).
///
/// Manages:
/// - Offline Extraction Queue (Auto-Process vs Manual Batch + Process Now)
/// - Offline AI Engines (Gemma 4 E2B `.litertlm` + GPU/CPU toggle; Whisper Base EN `int8`)
/// - Rest Timer Alert Mode (Sound + Vibrate vs Vibrate Only)
/// - Daily Nutrition Targets (Calories, Protein, Carbs, Fat)
/// - Entry to the Offline AI Benchmark screen
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  Future<void> _pickGemmaModel(BuildContext context) async {
    final controller = AppScope.of(context);
    final result = await FilePicker.platform.pickFiles(type: FileType.any);
    final path = result?.files.single.path;
    if (path != null && path.isNotEmpty) {
      await controller.setGemmaModelPath(path);
    }
  }

  Future<void> _editTargetDialog(
    BuildContext context, {
    required String title,
    required String unit,
    required double currentValue,
    required Future<void> Function(double next) onSave,
  }) async {
    final textCtrl =
        TextEditingController(text: currentValue.round().toString());
    final saved = await showDialog<double>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        backgroundColor: AnjaneyaColors.surface,
        title: Text('Edit $title', style: AnjaneyaTypography.sectionTitle),
        content: TextField(
          controller: textCtrl,
          autofocus: true,
          keyboardType: TextInputType.number,
          style: AnjaneyaTypography.metricValue,
          decoration: InputDecoration(suffixText: unit),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogCtx).pop(),
            child: const Text(
              'Cancel',
              style: TextStyle(color: AnjaneyaColors.textMuted),
            ),
          ),
          TextButton(
            onPressed: () {
              final parsed = double.tryParse(textCtrl.text.trim());
              if (parsed != null && parsed > 0) {
                Navigator.of(dialogCtx).pop(parsed);
              }
            },
            child: const Text(
              'Save',
              style: TextStyle(
                color: AnjaneyaColors.accent,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
    textCtrl.dispose();
    if (saved != null) {
      await onSave(saved);
    }
  }

  @override
  Widget build(BuildContext context) {
    final controller = AppScope.of(context);
    final targets = controller.targets;

    return Scaffold(
      backgroundColor: AnjaneyaColors.background,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            AnjaneyaSpace.lg,
            AnjaneyaSpace.sm,
            AnjaneyaSpace.lg,
            AnjaneyaSpace.xxl,
          ),
          children: [
            Row(
              children: [
                IconButton(
                  tooltip: 'Back',
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(
                    Icons.chevron_left,
                    size: 26,
                    color: AnjaneyaColors.textSecondary,
                  ),
                ),
                const SizedBox(width: 4),
                const Expanded(
                  child: Text(
                    'OFFLINE SETUP',
                    style: AnjaneyaTypography.displayTitle,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AnjaneyaSpace.lg),
            // Card 1: Offline Extraction Queue
            StreamBuilder<List<RawVoiceLog>>(
              stream: controller.db.watchPendingVoiceLogs(),
              builder: (context, pendingSnap) {
                final pendingCount = pendingSnap.data?.length ?? 0;
                return StreamBuilder<List<RawVoiceLog>>(
                  stream: controller.db.watchNeedsReviewLogs(),
                  builder: (context, reviewSnap) {
                    final reviewCount = reviewSnap.data?.length ?? 0;
                    final isAuto =
                        controller.queue.mode == QueueMode.autoProcess;
                    final isProcessing = controller.queue.isProcessing;

                    return AnjaneyaCard(
                      radius: AnjaneyaRadius.lg,
                      padding: const EdgeInsets.all(AnjaneyaSpace.lg),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Expanded(
                                child: Text(
                                  'Offline Extraction Queue',
                                  style: AnjaneyaTypography.sectionTitle,
                                ),
                              ),
                              Text(
                                isProcessing
                                    ? 'Parsing...'
                                    : pendingCount > 0
                                        ? '$pendingCount Pending'
                                        : 'Ready',
                                style: AnjaneyaTypography.bodyMuted.copyWith(
                                  color: AnjaneyaColors.accent,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text(
                            isAuto
                                ? 'Auto-Process: Gemma 4 E2B parses each utterance immediately in the background.'
                                : 'Manual Batch: Dictations save offline in SQLite until you tap Process Now.',
                            style: AnjaneyaTypography.bodyMuted,
                          ),
                          const SizedBox(height: AnjaneyaSpace.sm),
                          SwitchListTile.adaptive(
                            contentPadding: EdgeInsets.zero,
                            activeThumbColor: AnjaneyaColors.accent,
                            title: const Text(
                              'Auto-Process After Dictation',
                              style: AnjaneyaTypography.body,
                            ),
                            value: isAuto,
                            onChanged: (v) => controller.queue.setMode(
                              v ? QueueMode.autoProcess : QueueMode.manualBatch,
                            ),
                          ),
                          const SizedBox(height: AnjaneyaSpace.xs),
                          Wrap(
                            spacing: AnjaneyaSpace.sm,
                            runSpacing: AnjaneyaSpace.xs,
                            children: [
                              AnjaneyaSecondaryPillButton(
                                label: isProcessing
                                    ? 'Processing...'
                                    : 'Process Queue Now',
                                onPressed: isProcessing
                                    ? null
                                    : () => controller.processQueueNow(),
                              ),
                              if (reviewCount > 0)
                                AnjaneyaSecondaryPillButton(
                                  label: 'Review ($reviewCount)',
                                  onPressed: () =>
                                      showNeedsReviewSheet(context),
                                ),
                            ],
                          ),
                        ],
                      ),
                    );
                  },
                );
              },
            ),
            const SizedBox(height: AnjaneyaSpace.md),
            // Card 2: Offline AI Engines (Whisper Base EN + Gemma 4 E2B)
            AnjaneyaCard(
              radius: AnjaneyaRadius.lg,
              padding: const EdgeInsets.all(AnjaneyaSpace.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'Offline AI Engines',
                          style: AnjaneyaTypography.sectionTitle,
                        ),
                      ),
                      Text(
                        controller.hasGemmaModelFile &&
                                controller.hasSttModelDir
                            ? 'Ready'
                            : 'Check Paths',
                        style: AnjaneyaTypography.bodyMuted.copyWith(
                          color: controller.hasGemmaModelFile &&
                                  controller.hasSttModelDir
                              ? AnjaneyaColors.accent
                              : AnjaneyaColors.danger,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    'STT · WHISPER BASE EN (INT8)',
                    style: AnjaneyaTypography.microLabel,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    controller.sttModelDir,
                    style: AnjaneyaTypography.bodyMuted.copyWith(fontSize: 12),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          controller.isSttReady
                              ? 'Loaded in worker isolate'
                              : controller.isSttLoading
                                  ? 'Loading Whisper...'
                                  : controller.hasSttModelDir
                                      ? 'On disk · ready to load'
                                      : 'Model directory missing',
                          style: AnjaneyaTypography.bodyMuted.copyWith(
                            fontSize: 12,
                            color: controller.hasSttModelDir
                                ? AnjaneyaColors.accent
                                : AnjaneyaColors.danger,
                          ),
                        ),
                      ),
                      const SizedBox(width: AnjaneyaSpace.xs),
                      TextButton(
                        onPressed: controller.isSttLoading
                            ? null
                            : () => controller.ensureSttReady(),
                        child: const Text(
                          'Preload STT',
                          style: TextStyle(color: AnjaneyaColors.textPrimary),
                        ),
                      ),
                    ],
                  ),
                  const Divider(color: AnjaneyaColors.hairline, height: 20),
                  const Text(
                    'LLM · GEMMA 4 E2B (.LITERTLM)',
                    style: AnjaneyaTypography.microLabel,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    controller.gemmaModelPath.isEmpty
                        ? 'No .litertlm file selected'
                        : controller.gemmaModelPath,
                    style: AnjaneyaTypography.bodyMuted.copyWith(fontSize: 12),
                  ),
                  const SizedBox(height: AnjaneyaSpace.xs),
                  SwitchListTile.adaptive(
                    contentPadding: EdgeInsets.zero,
                    activeThumbColor: AnjaneyaColors.accent,
                    title: const Text(
                      'Accelerate Gemma on GPU',
                      style: AnjaneyaTypography.body,
                    ),
                    subtitle: const Text(
                      'OpenCL delegate (speculative decoding off)',
                      style: AnjaneyaTypography.bodyMuted,
                    ),
                    value: controller.useGpu,
                    onChanged: (v) => controller.setUseGpu(v),
                  ),
                  Center(
                    child: TextButton(
                      onPressed: () => _pickGemmaModel(context),
                      child: const Text(
                        'Change Model File (.litertlm)',
                        style: TextStyle(
                          color: AnjaneyaColors.textSecondary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AnjaneyaSpace.md),
            // Card 3: Rest Timer Alerts
            AnjaneyaCard(
              radius: AnjaneyaRadius.lg,
              padding: const EdgeInsets.all(AnjaneyaSpace.lg),
              child: SwitchListTile.adaptive(
                contentPadding: EdgeInsets.zero,
                activeThumbColor: AnjaneyaColors.accent,
                title: const Text(
                  'Rest Timer Sound + Vibrate',
                  style: AnjaneyaTypography.sectionTitle,
                ),
                subtitle: const Text(
                  'Off switches 75s/100s cues & alarms to Vibrate Only',
                  style: AnjaneyaTypography.bodyMuted,
                ),
                value: controller.restTimer.soundEnabled,
                onChanged: (v) => controller.setTimerSoundEnabled(v),
              ),
            ),
            const SizedBox(height: AnjaneyaSpace.md),
            // Card 4: Daily Nutrition Targets (exact locked Figma card)
            AnjaneyaCard(
              radius: AnjaneyaRadius.lg,
              padding: const EdgeInsets.all(AnjaneyaSpace.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Daily Nutrition Targets',
                    style: AnjaneyaTypography.sectionTitle,
                  ),
                  const SizedBox(height: AnjaneyaSpace.sm),
                  _TargetRow(
                    label: 'Calories',
                    value:
                        '${AnjaneyaFormatters.wholeWithCommas(targets.kcal)} kcal',
                    onTap: () => _editTargetDialog(
                      context,
                      title: 'Calories Target',
                      unit: 'kcal',
                      currentValue: targets.kcal,
                      onSave: (v) => controller.updateNutritionTargets(
                        targets.copyWith(kcal: v),
                      ),
                    ),
                  ),
                  const Divider(color: AnjaneyaColors.hairline, height: 1),
                  _TargetRow(
                    label: 'Protein',
                    value: '${targets.proteinG.round()} g',
                    onTap: () => _editTargetDialog(
                      context,
                      title: 'Protein Target',
                      unit: 'g',
                      currentValue: targets.proteinG,
                      onSave: (v) => controller.updateNutritionTargets(
                        targets.copyWith(proteinG: v),
                      ),
                    ),
                  ),
                  const Divider(color: AnjaneyaColors.hairline, height: 1),
                  _TargetRow(
                    label: 'Carbs',
                    value: '${targets.carbsG.round()} g',
                    onTap: () => _editTargetDialog(
                      context,
                      title: 'Carbs Target',
                      unit: 'g',
                      currentValue: targets.carbsG,
                      onSave: (v) => controller.updateNutritionTargets(
                        targets.copyWith(carbsG: v),
                      ),
                    ),
                  ),
                  const Divider(color: AnjaneyaColors.hairline, height: 1),
                  _TargetRow(
                    label: 'Fat',
                    value: '${targets.fatG.round()} g',
                    onTap: () => _editTargetDialog(
                      context,
                      title: 'Fat Target',
                      unit: 'g',
                      currentValue: targets.fatG,
                      onSave: (v) => controller.updateNutritionTargets(
                        targets.copyWith(fatG: v),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AnjaneyaSpace.md),
            // Card 5: Offline AI Benchmark Launcher
            AnjaneyaCard(
              radius: AnjaneyaRadius.lg,
              padding: const EdgeInsets.all(AnjaneyaSpace.lg),
              child: Row(
                children: [
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Offline AI Benchmark',
                          style: AnjaneyaTypography.sectionTitle,
                        ),
                        SizedBox(height: 4),
                        Text(
                          'Run 20-phrase Gemma 4 E2B & live STT diagnostics',
                          style: AnjaneyaTypography.bodyMuted,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: AnjaneyaSpace.sm),
                  AnjaneyaSecondaryPillButton(
                    label: 'Open',
                    onPressed: () {
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => const BenchmarkScreen(),
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TargetRow extends StatelessWidget {
  const _TargetRow({
    required this.label,
    required this.value,
    required this.onTap,
  });

  final String label;
  final String value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 14),
        child: Row(
          children: [
            Text(label, style: AnjaneyaTypography.bodyMuted),
            const Spacer(),
            Text(value, style: AnjaneyaTypography.metricValue),
            const SizedBox(width: 6),
            const Icon(
              Icons.chevron_right,
              size: 18,
              color: AnjaneyaColors.textMuted,
            ),
          ],
        ),
      ),
    );
  }
}
