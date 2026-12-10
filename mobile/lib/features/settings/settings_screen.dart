import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/services/app_controller.dart';
import '../../core/theme/anjaneya_tokens.dart';
import '../queue/extraction_queue_service.dart';

const MethodChannel _linkChannel = MethodChannel('dev.anjaneya/share');

class _ApiKeyGuide {
  const _ApiKeyGuide({
    required this.provider,
    required this.role,
    required this.url,
    required this.displayUrl,
    required this.steps,
  });

  final String provider;
  final String role;
  final String url;
  final String displayUrl;
  final List<String> steps;
}

const _geminiGuide = _ApiKeyGuide(
  provider: 'Google Gemini',
  role: 'Single Key · Voice + Meals',
  url: 'https://aistudio.google.com/apikey',
  displayUrl: 'aistudio.google.com/apikey',
  steps: [
    'Sign in with Google at aistudio.google.com/apikey.',
    'Tap Create API Key and copy the generated key.',
    'Paste it here — powers both Transcribe 1 voice recognition and meal parsing.',
  ],
);

const _groqGuide = _ApiKeyGuide(
  provider: 'Groq Cloud',
  role: 'A/B Test & Backup · Voice + Meals',
  url: 'https://console.groq.com/keys',
  displayUrl: 'console.groq.com/keys',
  steps: [
    'Sign in at console.groq.com/keys (free tier available).',
    'Tap Create API Key, name it "Anjaneya", and copy the gsk_... key.',
    'Paste it here to A/B test or use as automatic fallback.',
  ],
);

/// Minimal, borderless Settings screen separated strictly by razor-thin
/// hairlines and quiet uppercase section labels.
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({
    super.key,
    this.promptApiKeySetup = false,
  });

  /// When true (after finishing the app walkthrough), shows a subtle popup
  /// directing the user to follow the Setup Guide to configure their API keys.
  final bool promptApiKeySetup;

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _promptShown = false;

  @override
  void initState() {
    super.initState();
    if (widget.promptApiKeySetup) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || _promptShown) return;
        _promptShown = true;
        _showPostWalkthroughApiPrompt(context);
      });
    }
  }

  Future<void> _showPostWalkthroughApiPrompt(BuildContext context) async {
    final openGuide = await showDialog<bool>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        key: const Key('post_walkthrough_api_prompt'),
        backgroundColor: AnjaneyaColors.surfaceElevated,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AnjaneyaRadius.lg),
          side: BorderSide(
            color: AnjaneyaColors.accent.withValues(alpha: 0.35),
          ),
        ),
        title: Row(
          children: [
            const Icon(
              Icons.key_rounded,
              size: 20,
              color: AnjaneyaColors.accent,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'Set Up Your API Keys',
                style: AnjaneyaTypography.sectionTitle,
              ),
            ),
          ],
        ),
        content: Text(
          'Anjaneya won’t work until your API keys are configured. Tap Setup Guide below for quick links and step-by-step instructions to add your keys.',
          style: AnjaneyaTypography.bodyMuted.copyWith(height: 1.45),
        ),
        actions: [
          TextButton(
            key: const Key('api_prompt_later_button'),
            onPressed: () => Navigator.of(dialogCtx).pop(false),
            child: const Text(
              'Later',
              style: TextStyle(color: AnjaneyaColors.textMuted),
            ),
          ),
          TextButton(
            key: const Key('api_prompt_guide_button'),
            onPressed: () => Navigator.of(dialogCtx).pop(true),
            child: const Text(
              'Open Setup Guide',
              style: TextStyle(
                color: AnjaneyaColors.accent,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );

    if (openGuide == true && context.mounted) {
      await _showApiKeyGuideDialog(
        context,
        guides: const [_geminiGuide, _groqGuide],
        title: 'API Key Setup Guide',
      );
    }
  }

  String _maskApiKey(String key) {
    final trimmed = key.trim();
    if (trimmed.isEmpty) return 'Not set';
    if (trimmed.length <= 8) return '••••••••';
    return '${trimmed.substring(0, 4)}••••${trimmed.substring(trimmed.length - 4)}';
  }

  Future<void> _openExternalUrl(BuildContext context, String url) async {
    try {
      await _linkChannel.invokeMethod('openUrl', {'url': url});
    } catch (_) {
      await Clipboard.setData(ClipboardData(text: url));
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Link copied: $url')),
        );
      }
    }
  }

  Future<void> _showApiKeyGuideDialog(
    BuildContext context, {
    required List<_ApiKeyGuide> guides,
    required String title,
  }) async {
    await showDialog<void>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        backgroundColor: AnjaneyaColors.surfaceElevated,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AnjaneyaRadius.lg),
          side: const BorderSide(color: AnjaneyaColors.hairline),
        ),
        title: Row(
          children: [
            Expanded(
              child: Text(title, style: AnjaneyaTypography.sectionTitle),
            ),
            IconButton(
              tooltip: 'Close',
              visualDensity: VisualDensity.compact,
              onPressed: () => Navigator.of(dialogCtx).pop(),
              icon: const Icon(
                Icons.close,
                size: 18,
                color: AnjaneyaColors.textMuted,
              ),
            ),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Keys are stored strictly on your phone. Workouts and Personal Staples always work offline without any key.',
                style: AnjaneyaTypography.bodyMuted.copyWith(fontSize: 12),
              ),
              const SizedBox(height: AnjaneyaSpace.md),
              for (var i = 0; i < guides.length; i++) ...[
                _GuideBlock(
                  guide: guides[i],
                  onOpenUrl: () => _openExternalUrl(dialogCtx, guides[i].url),
                  onCopyUrl: () async {
                    await Clipboard.setData(
                      ClipboardData(text: guides[i].url),
                    );
                    if (dialogCtx.mounted) {
                      ScaffoldMessenger.of(dialogCtx).showSnackBar(
                        SnackBar(
                          content: Text('Copied ${guides[i].displayUrl}'),
                        ),
                      );
                    }
                  },
                ),
                if (i < guides.length - 1) ...[
                  const SizedBox(height: AnjaneyaSpace.md),
                  const _Hairline(),
                  const SizedBox(height: AnjaneyaSpace.md),
                ],
              ],
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _editApiKeyDialog(
    BuildContext context, {
    required String title,
    required String description,
    required String hintText,
    required String currentValue,
    required _ApiKeyGuide guide,
    required Future<void> Function(String next) onSave,
  }) async {
    final saved = await showDialog<String>(
      context: context,
      builder: (dialogCtx) => _ApiKeyEditDialog(
        title: title,
        description: description,
        hintText: hintText,
        initialValue: currentValue,
        guide: guide,
        onOpenGuide: () => _showApiKeyGuideDialog(
          dialogCtx,
          guides: [guide],
          title: '${guide.provider} Setup',
        ),
      ),
    );
    if (saved != null && mounted) {
      await onSave(saved);
    }
  }

  @override
  Widget build(BuildContext context) {
    final controller = AppScope.of(context);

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
                      ? 'Workouts & staples instant; meals via Groq/Gemini'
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
            Row(
              children: [
                const Expanded(child: _SectionLabel('VOICE & MEAL ENGINES')),
                InkWell(
                  key: const Key('settings_api_guide_button'),
                  borderRadius: BorderRadius.circular(AnjaneyaRadius.pill),
                  onTap: () => _showApiKeyGuideDialog(
                    context,
                    guides: const [_geminiGuide, _groqGuide],
                    title: 'API Key Setup Guide',
                  ),
                  child: Padding(
                    padding: const EdgeInsets.only(
                      left: 8,
                      right: 2,
                      bottom: AnjaneyaSpace.xs,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.help_outline_rounded,
                          size: 13,
                          color: AnjaneyaColors.accent,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          'Setup guide',
                          style: AnjaneyaTypography.microLabel.copyWith(
                            color: AnjaneyaColors.accent,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            _ProviderModeRow(
              mode: controller.aiProviderMode,
              onSelect: controller.setAiProviderMode,
            ),
            const _Hairline(),
            _ActionRow(
              title: 'Gemini API Key',
              trailing: _maskApiKey(controller.cloudApiKey),
              accentTrailing: controller.hasCloudApiKey,
              dangerTrailing: !controller.hasCloudSttKey,
              onTap: () => _editApiKeyDialog(
                context,
                title: 'Gemini API Key',
                description:
                    'Stored locally on this phone only. Powers both Google Transcribe 1 voice recognition and meal parsing.',
                hintText: 'Paste your Google AI Studio key',
                currentValue: controller.cloudApiKey,
                guide: _geminiGuide,
                onSave: controller.setCloudApiKey,
              ),
            ),
            const _Hairline(),
            _ActionRow(
              title: 'Groq API Key',
              trailing: _maskApiKey(controller.groqApiKey),
              accentTrailing: controller.hasGroqApiKey,
              dangerTrailing:
                  controller.aiProviderMode == AiProviderMode.groq &&
                      !controller.hasGroqApiKey,
              onTap: () => _editApiKeyDialog(
                context,
                title: 'Groq API Key',
                description:
                    'Stored locally on this phone only. Powers Groq Whisper voice recognition and meal parsing for A/B testing or fallback.',
                hintText: 'Paste your Groq API key (gsk_...)',
                currentValue: controller.groqApiKey,
                guide: _groqGuide,
                onSave: controller.setGroqApiKey,
              ),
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

class _ProviderModeRow extends StatelessWidget {
  const _ProviderModeRow({
    required this.mode,
    required this.onSelect,
  });

  final AiProviderMode mode;
  final ValueChanged<AiProviderMode> onSelect;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        children: [
          const Expanded(
            child: Text('Active Provider', style: AnjaneyaTypography.body),
          ),
          Container(
            padding: const EdgeInsets.all(3),
            decoration: BoxDecoration(
              color: AnjaneyaColors.surface,
              borderRadius: BorderRadius.circular(AnjaneyaRadius.pill),
              border: Border.all(color: AnjaneyaColors.hairline),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                _ModeChip(
                  key: const Key('provider_mode_gemini'),
                  label: 'Gemini',
                  selected: mode == AiProviderMode.gemini,
                  onTap: () => onSelect(AiProviderMode.gemini),
                ),
                _ModeChip(
                  key: const Key('provider_mode_groq'),
                  label: 'Groq',
                  selected: mode == AiProviderMode.groq,
                  onTap: () => onSelect(AiProviderMode.groq),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ModeChip extends StatelessWidget {
  const _ModeChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
        decoration: BoxDecoration(
          color: selected ? AnjaneyaColors.accentTint : Colors.transparent,
          borderRadius: BorderRadius.circular(AnjaneyaRadius.pill),
        ),
        child: Text(
          label,
          style: AnjaneyaTypography.microLabel.copyWith(
            fontSize: 11,
            letterSpacing: 0.4,
            color: selected
                ? AnjaneyaColors.accent
                : AnjaneyaColors.textMuted,
          ),
        ),
      ),
    );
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

class _GuideBlock extends StatelessWidget {
  const _GuideBlock({
    required this.guide,
    required this.onOpenUrl,
    required this.onCopyUrl,
  });

  final _ApiKeyGuide guide;
  final VoidCallback onOpenUrl;
  final VoidCallback onCopyUrl;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                guide.provider,
                style: AnjaneyaTypography.body.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            Text(
              guide.role,
              style: AnjaneyaTypography.microLabel.copyWith(
                fontSize: 9.5,
                color: AnjaneyaColors.accent,
                letterSpacing: 0.4,
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        for (var i = 0; i < guide.steps.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${i + 1}. ',
                  style: AnjaneyaTypography.bodyMuted.copyWith(
                    fontSize: 12,
                    color: AnjaneyaColors.accent,
                  ),
                ),
                Expanded(
                  child: Text(
                    guide.steps[i],
                    style: AnjaneyaTypography.bodyMuted.copyWith(
                      fontSize: 12,
                      color: AnjaneyaColors.textSecondary,
                      height: 1.35,
                    ),
                  ),
                ),
              ],
            ),
          ),
        const SizedBox(height: 6),
        Row(
          children: [
            InkWell(
              onTap: onOpenUrl,
              borderRadius: BorderRadius.circular(AnjaneyaRadius.pill),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 2),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.open_in_new_rounded,
                      size: 13,
                      color: AnjaneyaColors.accent,
                    ),
                    const SizedBox(width: 5),
                    Text(
                      guide.displayUrl,
                      style: AnjaneyaTypography.bodyMuted.copyWith(
                        fontSize: 12,
                        color: AnjaneyaColors.accent,
                        decoration: TextDecoration.underline,
                        decorationColor: AnjaneyaColors.accent,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const Spacer(),
            IconButton(
              tooltip: 'Copy link',
              visualDensity: VisualDensity.compact,
              onPressed: onCopyUrl,
              icon: const Icon(
                Icons.copy_rounded,
                size: 15,
                color: AnjaneyaColors.textMuted,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _ApiKeyEditDialog extends StatefulWidget {
  const _ApiKeyEditDialog({
    required this.title,
    required this.description,
    required this.hintText,
    required this.initialValue,
    required this.guide,
    required this.onOpenGuide,
  });

  final String title;
  final String description;
  final String hintText;
  final String initialValue;
  final _ApiKeyGuide guide;
  final VoidCallback onOpenGuide;

  @override
  State<_ApiKeyEditDialog> createState() => _ApiKeyEditDialogState();
}

class _ApiKeyEditDialogState extends State<_ApiKeyEditDialog> {
  late final TextEditingController _textCtrl;

  @override
  void initState() {
    super.initState();
    _textCtrl = TextEditingController(text: widget.initialValue);
  }

  @override
  void dispose() {
    _textCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final hasKey = widget.initialValue.trim().isNotEmpty;
    return AlertDialog(
      backgroundColor: AnjaneyaColors.surfaceElevated,
      title: Text(widget.title, style: AnjaneyaTypography.sectionTitle),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(widget.description, style: AnjaneyaTypography.bodyMuted),
          const SizedBox(height: AnjaneyaSpace.md),
          TextField(
            controller: _textCtrl,
            autofocus: true,
            obscureText: true,
            enableSuggestions: false,
            autocorrect: false,
            style: AnjaneyaTypography.body,
            decoration: InputDecoration(hintText: widget.hintText),
          ),
          const SizedBox(height: AnjaneyaSpace.sm),
          InkWell(
            borderRadius: BorderRadius.circular(AnjaneyaRadius.sm),
            onTap: widget.onOpenGuide,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.open_in_new_rounded,
                    size: 13,
                    color: AnjaneyaColors.accent,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    'How to get this key (${widget.guide.displayUrl})',
                    style: AnjaneyaTypography.bodyMuted.copyWith(
                      fontSize: 12,
                      color: AnjaneyaColors.accent,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
      actions: [
        if (hasKey)
          TextButton(
            onPressed: () => Navigator.of(context).pop(''),
            child: const Text(
              'Clear',
              style: TextStyle(color: AnjaneyaColors.danger),
            ),
          ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text(
            'Cancel',
            style: TextStyle(color: AnjaneyaColors.textMuted),
          ),
        ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(_textCtrl.text.trim()),
          child: const Text(
            'Save',
            style: TextStyle(
              color: AnjaneyaColors.accent,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }
}
