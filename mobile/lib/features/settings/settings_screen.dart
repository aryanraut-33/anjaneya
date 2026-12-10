import 'package:material_ui/material_ui.dart';

import '../../core/services/app_controller.dart';
import '../../core/theme/anjaneya_tokens.dart';
import '../../core/theme/date_formatters.dart';
import '../queue/extraction_queue_service.dart';

/// Minimal, borderless Settings screen separated strictly by razor-thin
/// hairlines and quiet uppercase section labels.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  String _maskApiKey(String key) {
    final trimmed = key.trim();
    if (trimmed.isEmpty) return 'Not set';
    if (trimmed.length <= 8) return '••••••••';
    return '${trimmed.substring(0, 4)}••••${trimmed.substring(trimmed.length - 4)}';
  }

  Future<void> _editApiKeyDialog(
    BuildContext context, {
    required String title,
    required String description,
    required String hintText,
    required String currentValue,
    required Future<void> Function(String next) onSave,
  }) async {
    final textCtrl = TextEditingController(text: currentValue);
    final hasKey = currentValue.trim().isNotEmpty;
    final saved = await showDialog<String>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        backgroundColor: AnjaneyaColors.surfaceElevated,
        title: Text(title, style: AnjaneyaTypography.sectionTitle),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(description, style: AnjaneyaTypography.bodyMuted),
            const SizedBox(height: AnjaneyaSpace.md),
            TextField(
              controller: textCtrl,
              autofocus: true,
              obscureText: true,
              enableSuggestions: false,
              autocorrect: false,
              style: AnjaneyaTypography.body,
              decoration: InputDecoration(hintText: hintText),
            ),
          ],
        ),
        actions: [
          if (hasKey)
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
      await onSave(saved);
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
            ValueListenableBuilder<QueueSnapshot>(
              valueListenable: controller.queue.state,
              builder: (context, snapshot, _) {
                final isAuto = snapshot.mode == QueueMode.autoProcess;
                return _ToggleRow(
                  title: 'Auto-Process After Dictation',
                  subtitle: isAuto
                      ? 'Workouts & staples instant; meals via Gemini'
                      : 'Queues logs until manual sync',
                  value: isAuto,
                  onChanged: (v) => controller.queue.setMode(
                    v ? QueueMode.autoProcess : QueueMode.manualBatch,
                  ),
                );
              },
            ),

            const SizedBox(height: AnjaneyaSpace.xl),

            // Section 2: Voice & Meal Engines
            const _SectionLabel('VOICE & MEAL ENGINES'),
            _ActionRow(
              title: 'Sarvam AI Key (Primary STT)',
              subtitle: 'Saaras v4 · Primary speech recognition',
              trailing: _maskApiKey(controller.sarvamApiKey),
              accentTrailing: controller.hasSarvamApiKey,
              dangerTrailing: !controller.hasCloudSttKey,
              onTap: () => _editApiKeyDialog(
                context,
                title: 'Sarvam AI API Key (BYOK)',
                description:
                    'Stored locally on this phone only. Used as primary speech-to-text via Sarvam Saaras v4.',
                hintText: 'Paste your Sarvam AI subscription key',
                currentValue: controller.sarvamApiKey,
                onSave: controller.setSarvamApiKey,
              ),
            ),
            const _Hairline(),
            _ActionRow(
              title: 'Groq API Key (BYOK)',
              subtitle: 'Whisper v3 Turbo STT + Llama 3.3 Meal LLM',
              trailing: _maskApiKey(controller.groqApiKey),
              accentTrailing: controller.hasGroqApiKey,
              dangerTrailing: !controller.hasMealLlmKey,
              onTap: () => _editApiKeyDialog(
                context,
                title: 'Groq API Key (BYOK)',
                description:
                    'Stored locally on this phone only. Powers non-staple meal parsing (Llama 3.3) and automatic STT fallback.',
                hintText: 'Paste your Groq API key (gsk_...)',
                currentValue: controller.groqApiKey,
                onSave: controller.setGroqApiKey,
              ),
            ),
            const _Hairline(),
            _ActionRow(
              title: 'Gemini API Key (Optional)',
              subtitle: 'Gemini 3.1 Flash-Lite · Meal LLM fallback',
              trailing: _maskApiKey(controller.cloudApiKey),
              accentTrailing: controller.hasCloudApiKey,
              onTap: () => _editApiKeyDialog(
                context,
                title: 'Gemini API Key (BYOK)',
                description:
                    'Stored locally on this phone only. Optional fallback for non-staple meals if Groq is unavailable.',
                hintText: 'Paste your Google AI Studio key',
                currentValue: controller.cloudApiKey,
                onSave: controller.setCloudApiKey,
              ),
            ),
            const _Hairline(),
            _ActionRow(
              title: 'Offline Whisper Fallback',
              subtitle: 'Whisper Base EN (int8) · No-signal backup',
              trailing: controller.hasSttModelDir
                  ? (controller.isSttLoading ? 'Loading...' : 'Installed')
                  : 'Not installed',
              accentTrailing: controller.hasSttModelDir,
              dangerTrailing:
                  !controller.hasCloudSttKey && !controller.hasSttModelDir,
              onTap: controller.isSttLoading || !controller.hasSttModelDir
                  ? null
                  : () => controller.ensureSttReady(),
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
            const SizedBox(height: AnjaneyaSpace.lg),
            const _SectionLabel('GUIDE'),
            _ActionRow(
              title: 'App Walkthrough',
              subtitle: 'Replay the guided tour across all screens',
              trailing: 'Start',
              accentTrailing: true,
              onTap: () async {
                await controller.restartWalkthrough();
                if (context.mounted) {
                  Navigator.of(context).pop();
                }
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
