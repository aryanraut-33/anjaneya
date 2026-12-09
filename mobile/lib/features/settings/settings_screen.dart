import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/database/app_database.dart';
import '../../core/services/app_controller.dart';
import '../../core/theme/anjaneya_tokens.dart';
import '../../core/theme/date_formatters.dart';
import '../benchmark/benchmark_screen.dart';
import '../queue/extraction_queue_service.dart';
import '../queue/needs_review_sheet.dart';

/// Minimal, borderless Settings screen separated strictly by razor-thin
/// hairlines and quiet uppercase section labels (zero stacked boxes).
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  String _basename(String path, String fallback) {
    final trimmed = path.trim();
    if (trimmed.isEmpty) return fallback;
    final parts = trimmed.split('/');
    final last = parts.isNotEmpty ? parts.last : trimmed;
    return last.isEmpty ? fallback : last;
  }

  String _maskApiKey(String key) {
    final trimmed = key.trim();
    if (trimmed.isEmpty) return 'Not set';
    if (trimmed.length <= 8) return '••••••••';
    return '${trimmed.substring(0, 4)}••••${trimmed.substring(trimmed.length - 4)}';
  }

  Future<void> _editCloudApiKeyDialog(BuildContext context) async {
    final controller = AppScope.of(context);
    final textCtrl = TextEditingController(text: controller.cloudApiKey);
    final saved = await showDialog<String>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        backgroundColor: AnjaneyaColors.surfaceElevated,
        title: const Text(
          'Gemini API Key (BYOK)',
          style: AnjaneyaTypography.sectionTitle,
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Stored locally on this phone only. Used strictly for complex / non-staple meals when Cloud Meal Parsing is on.',
              style: AnjaneyaTypography.bodyMuted,
            ),
            const SizedBox(height: AnjaneyaSpace.md),
            TextField(
              controller: textCtrl,
              autofocus: true,
              obscureText: true,
              enableSuggestions: false,
              autocorrect: false,
              style: AnjaneyaTypography.body,
              decoration: const InputDecoration(
                hintText: 'Paste your Google AI Studio key',
              ),
            ),
          ],
        ),
        actions: [
          if (controller.hasCloudApiKey)
            TextButton(
              onPressed: () => Navigator.of(dialogCtx).pop(''),
              child: const Text(
                'Clear',
                style: TextStyle(color: AnjaneyaColors.danger),
              ),
            ),
          TextButton(
            onPressed: () => Navigator.of(dialogCtx).pop(),
            child: const Text(
              'Cancel',
              style: TextStyle(color: AnjaneyaColors.textMuted),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogCtx).pop(textCtrl.text.trim()),
            child: const Text(
              'Save',
              style: TextStyle(
                color: AnjaneyaColors.accent,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
    textCtrl.dispose();
    if (saved != null) {
      await controller.setCloudApiKey(saved);
    }
  }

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
        backgroundColor: AnjaneyaColors.surfaceElevated,
        title: Text(title, style: AnjaneyaTypography.sectionTitle),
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
                fontWeight: FontWeight.w600,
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
                  visualDensity: VisualDensity.compact,
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(
                    Icons.chevron_left,
                    size: 24,
                    color: AnjaneyaColors.textSecondary,
                  ),
                ),
                const SizedBox(width: 4),
                const Expanded(
                  child: Text(
                    'SETTINGS',
                    style: AnjaneyaTypography.displayTitle,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AnjaneyaSpace.xl),

            // Section 1: Extraction Queue
            const _SectionLabel('EXTRACTION'),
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

                    return Column(
                      children: [
                        _ToggleRow(
                          title: 'Auto-Process After Dictation',
                          subtitle: isAuto
                              ? 'Parses logs automatically'
                              : 'Queues logs until manual sync',
                          value: isAuto,
                          onChanged: (v) => controller.queue.setMode(
                            v ? QueueMode.autoProcess : QueueMode.manualBatch,
                          ),
                        ),
                        const _Hairline(),
                        _ActionRow(
                          title: 'Process Queue',
                          trailing: isProcessing
                              ? 'Parsing...'
                              : pendingCount > 0
                                  ? '$pendingCount pending'
                                  : 'Up to date',
                          accentTrailing: isProcessing || pendingCount > 0,
                          onTap: isProcessing
                              ? null
                              : () => controller.processQueueNow(),
                        ),
                        if (reviewCount > 0) ...[
                          const _Hairline(),
                          _ActionRow(
                            title: 'Needs Review',
                            trailing: '$reviewCount',
                            accentTrailing: true,
                            onTap: () => showNeedsReviewSheet(context),
                          ),
                        ],
                      ],
                    );
                  },
                );
              },
            ),

            const SizedBox(height: AnjaneyaSpace.xl),

            // Section 2: Meal & Voice Engines
            const _SectionLabel('MEAL & VOICE ENGINES'),
            _ActionRow(
              title: 'Speech Recognition',
              subtitle: 'Whisper Base EN (int8) · Workouts parse instantly',
              trailing: controller.isSttReady
                  ? 'Loaded'
                  : controller.isSttLoading
                      ? 'Loading...'
                      : controller.hasSttModelDir
                          ? 'Preload'
                          : 'Missing',
              accentTrailing: controller.hasSttModelDir,
              dangerTrailing: !controller.hasSttModelDir,
              onTap: controller.isSttLoading
                  ? null
                  : () => controller.ensureSttReady(),
            ),
            const _Hairline(),
            _ToggleRow(
              title: 'Cloud Meal Parsing (BYOK)',
              subtitle: controller.useCloudForMeals
                  ? 'Gemini 2.5 Flash-Lite for non-staple meals'
                  : '100% local Gemma 4 E2B for non-staple meals',
              value: controller.useCloudForMeals,
              onChanged: (v) => controller.setUseCloudForMeals(v),
            ),
            const _Hairline(),
            _ActionRow(
              title: 'Gemini API Key',
              subtitle: 'User-supplied key · never bundled',
              trailing: _maskApiKey(controller.cloudApiKey),
              accentTrailing: controller.hasCloudApiKey,
              dangerTrailing:
                  controller.useCloudForMeals && !controller.hasCloudApiKey,
              onTap: () => _editCloudApiKeyDialog(context),
            ),
            const _Hairline(),
            _ActionRow(
              title: 'Local Language Model',
              subtitle: _basename(
                controller.gemmaModelPath,
                'Select .litertlm file',
              ),
              trailing: controller.hasGemmaModelFile ? 'Change' : 'Select',
              accentTrailing: controller.hasGemmaModelFile,
              dangerTrailing:
                  !controller.useCloudForMeals && !controller.hasGemmaModelFile,
              onTap: () => _pickGemmaModel(context),
            ),
            const _Hairline(),
            _ToggleRow(
              title: 'GPU Acceleration',
              subtitle: 'OpenCL delegate for local Gemma',
              value: controller.useGpu,
              onChanged: (v) => controller.setUseGpu(v),
            ),

            const SizedBox(height: AnjaneyaSpace.xl),

            // Section 3: Rest Alarm
            const _SectionLabel('REST ALARM'),
            _ToggleRow(
              title: 'Alarm Sound & Cues',
              subtitle: controller.restTimer.soundEnabled
                  ? 'Alarm ringtone + warning chimes'
                  : 'Vibrate only',
              value: controller.restTimer.soundEnabled,
              onChanged: (v) => controller.setTimerSoundEnabled(v),
            ),

            const SizedBox(height: AnjaneyaSpace.xl),

            // Section 4: Daily Nutrition Targets
            const _SectionLabel('DAILY TARGETS'),
            _ActionRow(
              title: 'Calories',
              trailing:
                  '${AnjaneyaFormatters.wholeWithCommas(targets.kcal)} kcal',
              onTap: () => _editTargetDialog(
                context,
                title: 'Calories Target',
                unit: 'kcal',
                currentValue: targets.kcal,
                onSave: (v) =>
                    controller.updateNutritionTargets(targets.copyWith(kcal: v)),
              ),
            ),
            const _Hairline(),
            _ActionRow(
              title: 'Protein',
              trailing: '${targets.proteinG.round()} g',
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
            const _Hairline(),
            _ActionRow(
              title: 'Carbs',
              trailing: '${targets.carbsG.round()} g',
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
            const _Hairline(),
            _ActionRow(
              title: 'Fat',
              trailing: '${targets.fatG.round()} g',
              onTap: () => _editTargetDialog(
                context,
                title: 'Fat Target',
                unit: 'g',
                currentValue: targets.fatG,
                onSave: (v) =>
                    controller.updateNutritionTargets(targets.copyWith(fatG: v)),
              ),
            ),

            const SizedBox(height: AnjaneyaSpace.xl),

            // Section 5: Diagnostics
            const _SectionLabel('DIAGNOSTICS'),
            _ActionRow(
              title: 'Offline AI Benchmark',
              subtitle: '20-phrase LLM & live STT test runner',
              trailing: 'Open',
              onTap: () {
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
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AnjaneyaSpace.xs),
      child: Text(
        text,
        style: AnjaneyaTypography.microLabel.copyWith(
          color: AnjaneyaColors.textSubtle,
        ),
      ),
    );
  }
}

class _Hairline extends StatelessWidget {
  const _Hairline();

  @override
  Widget build(BuildContext context) {
    return const Divider(color: AnjaneyaColors.hairline, height: 1);
  }
}

class _ActionRow extends StatelessWidget {
  const _ActionRow({
    required this.title,
    required this.trailing,
    this.subtitle,
    this.accentTrailing = false,
    this.dangerTrailing = false,
    this.onTap,
  });

  final String title;
  final String? subtitle;
  final String trailing;
  final bool accentTrailing;
  final bool dangerTrailing;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final trailingColor = dangerTrailing
        ? AnjaneyaColors.danger
        : accentTrailing
            ? AnjaneyaColors.accent
            : AnjaneyaColors.textSecondary;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AnjaneyaRadius.sm),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 14),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: AnjaneyaTypography.body),
                  if (subtitle != null) ...[
                    const SizedBox(height: 2),
                    Text(
                      subtitle!,
                      style: AnjaneyaTypography.bodyMuted.copyWith(
                        fontSize: 12,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: AnjaneyaSpace.sm),
            Text(
              trailing,
              style: AnjaneyaTypography.metricValue.copyWith(
                fontSize: 13.5,
                color: trailingColor,
              ),
            ),
            if (onTap != null) ...[
              const SizedBox(width: 4),
              const Icon(
                Icons.chevron_right,
                size: 17,
                color: AnjaneyaColors.textSubtle,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _ToggleRow extends StatelessWidget {
  const _ToggleRow({
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () => onChanged(!value),
      borderRadius: BorderRadius.circular(AnjaneyaRadius.sm),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: AnjaneyaTypography.body),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: AnjaneyaTypography.bodyMuted.copyWith(fontSize: 12),
                  ),
                ],
              ),
            ),
            const SizedBox(width: AnjaneyaSpace.sm),
            Switch.adaptive(
              value: value,
              activeThumbColor: AnjaneyaColors.accent,
              onChanged: onChanged,
            ),
          ],
        ),
      ),
    );
  }
}
