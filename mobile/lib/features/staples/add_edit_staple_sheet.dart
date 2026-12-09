import 'package:material_ui/material_ui.dart';

import '../../core/database/app_database.dart';
import '../../core/services/app_controller.dart';
import '../../core/theme/anjaneya_tokens.dart';
import '../../core/theme/anjaneya_widgets.dart';
import '../../core/theme/date_formatters.dart';

/// Opens the locked Figma `Add / Edit Personal Staple` sheet (`09-add-personal-staple.png`, `FR-11`).
Future<void> showAddEditStapleSheet(
  BuildContext context, {
  PersonalStapleRecord? existing,
}) {
  final controller = AppScope.of(context);
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AnjaneyaColors.surface,
    builder: (sheetCtx) => AppScope(
      controller: controller,
      child: _AddEditStapleSheet(existing: existing),
    ),
  );
}

class _AddEditStapleSheet extends StatefulWidget {
  const _AddEditStapleSheet({this.existing});

  final PersonalStapleRecord? existing;

  @override
  State<_AddEditStapleSheet> createState() => _AddEditStapleSheetState();
}

class _AddEditStapleSheetState extends State<_AddEditStapleSheet> {
  late final TextEditingController _triggerController;
  late final TextEditingController _canonicalController;
  late final TextEditingController _quantityController;
  late final TextEditingController _kcalController;
  late final TextEditingController _proteinController;
  late final TextEditingController _carbsController;
  late final TextEditingController _fatController;
  String? _error;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _triggerController = TextEditingController(text: e?.triggerPhrase ?? '');
    _canonicalController = TextEditingController(text: e?.canonicalName ?? '');
    _quantityController =
        TextEditingController(text: e?.defaultQuantity ?? '1 serving');
    _kcalController = TextEditingController(
      text: e == null ? '' : AnjaneyaFormatters.compactNumber(e.kcal),
    );
    _proteinController = TextEditingController(
      text: e == null ? '' : AnjaneyaFormatters.compactNumber(e.proteinG),
    );
    _carbsController = TextEditingController(
      text: e == null ? '' : AnjaneyaFormatters.compactNumber(e.carbsG),
    );
    _fatController = TextEditingController(
      text: e == null ? '' : AnjaneyaFormatters.compactNumber(e.fatG),
    );
  }

  @override
  void dispose() {
    _triggerController.dispose();
    _canonicalController.dispose();
    _quantityController.dispose();
    _kcalController.dispose();
    _proteinController.dispose();
    _carbsController.dispose();
    _fatController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final trigger = _triggerController.text.trim();
    final canonical = _canonicalController.text.trim().isEmpty
        ? trigger
        : _canonicalController.text.trim();
    final quantity = _quantityController.text.trim().isEmpty
        ? '1 serving'
        : _quantityController.text.trim();
    final kcal = double.tryParse(_kcalController.text.trim());
    final protein = double.tryParse(_proteinController.text.trim()) ?? 0;
    final carbs = double.tryParse(_carbsController.text.trim()) ?? 0;
    final fat = double.tryParse(_fatController.text.trim()) ?? 0;

    if (trigger.isEmpty) {
      setState(() => _error = 'Enter a spoken trigger phrase.');
      return;
    }
    if (kcal == null || kcal < 0 || protein < 0 || carbs < 0 || fat < 0) {
      setState(() => _error = 'Enter valid non-negative numbers for macros.');
      return;
    }

    final controller = AppScope.of(context);
    if (widget.existing != null &&
        widget.existing!.triggerPhrase != trigger.toLowerCase()) {
      await controller.db.deletePersonalStaple(widget.existing!.id);
    }
    await controller.db.upsertPersonalStaple(
      triggerPhrase: trigger,
      canonicalName: canonical,
      defaultQuantity: quantity,
      kcal: kcal,
      proteinG: protein,
      carbsG: carbs,
      fatG: fat,
    );
    if (mounted) Navigator.of(context).pop();
  }

  Future<void> _delete() async {
    final existing = widget.existing;
    if (existing == null) return;
    final controller = AppScope.of(context);
    await controller.db.deletePersonalStaple(existing.id);
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    return SafeArea(
      top: false,
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          AnjaneyaSpace.lg,
          AnjaneyaSpace.sm,
          AnjaneyaSpace.lg,
          AnjaneyaSpace.lg + bottomInset,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SheetDragHandle(),
              const Text(
                'PERSONAL STAPLE',
                style: AnjaneyaTypography.displayTitle,
              ),
              const SizedBox(height: AnjaneyaSpace.lg),
              const Text(
                'SPOKEN TRIGGER PHRASE',
                style: AnjaneyaTypography.microLabel,
              ),
              const SizedBox(height: 6),
              TextField(
                controller: _triggerController,
                style: AnjaneyaTypography.body.copyWith(
                  color: AnjaneyaColors.accent,
                  fontWeight: FontWeight.w600,
                ),
                decoration: const InputDecoration(
                  hintText: 'e.g. my protein shake',
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'Matched automatically whenever spoken offline',
                style: AnjaneyaTypography.bodyMuted,
              ),
              const SizedBox(height: AnjaneyaSpace.md),
              const Text(
                'RECIPE / DISPLAY NAME',
                style: AnjaneyaTypography.microLabel,
              ),
              const SizedBox(height: 6),
              TextField(
                controller: _canonicalController,
                style: AnjaneyaTypography.body,
                decoration: const InputDecoration(
                  hintText: 'e.g. 2 scoops whey, 250 ml milk, 25 g almonds',
                ),
              ),
              const SizedBox(height: AnjaneyaSpace.sm),
              const Text(
                'DEFAULT QUANTITY',
                style: AnjaneyaTypography.microLabel,
              ),
              const SizedBox(height: 6),
              TextField(
                controller: _quantityController,
                style: AnjaneyaTypography.body,
                decoration: const InputDecoration(
                  hintText: 'e.g. 1 serving',
                ),
              ),
              const SizedBox(height: AnjaneyaSpace.md),
              Row(
                children: [
                  Expanded(
                    child: _NumberInput(
                      label: 'KCAL',
                      controller: _kcalController,
                      hint: '759',
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _NumberInput(
                      label: 'PROTEIN (G)',
                      controller: _proteinController,
                      hint: '55.3',
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AnjaneyaSpace.sm),
              Row(
                children: [
                  Expanded(
                    child: _NumberInput(
                      label: 'CARBS (G)',
                      controller: _carbsController,
                      hint: '60.2',
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _NumberInput(
                      label: 'FAT (G)',
                      controller: _fatController,
                      hint: '34.4',
                    ),
                  ),
                ],
              ),
              if (_error != null) ...[
                const SizedBox(height: AnjaneyaSpace.sm),
                Text(
                  _error!,
                  style: AnjaneyaTypography.bodyMuted.copyWith(
                    color: AnjaneyaColors.danger,
                  ),
                ),
              ],
              if (widget.existing != null) ...[
                const SizedBox(height: AnjaneyaSpace.sm),
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton.icon(
                    onPressed: _delete,
                    icon: const Icon(
                      Icons.delete_outline,
                      size: 18,
                      color: AnjaneyaColors.danger,
                    ),
                    label: const Text(
                      'Delete Staple',
                      style: TextStyle(color: AnjaneyaColors.danger),
                    ),
                  ),
                ),
              ],
              const SizedBox(height: AnjaneyaSpace.md),
              Row(
                children: [
                  Expanded(
                    child: AnjaneyaSecondaryPillButton(
                      label: 'Cancel',
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                  ),
                  const SizedBox(width: AnjaneyaSpace.sm),
                  Expanded(
                    child: AnjaneyaPrimaryPillButton(
                      label: 'Save Staple',
                      onPressed: _save,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NumberInput extends StatelessWidget {
  const _NumberInput({
    required this.label,
    required this.controller,
    required this.hint,
  });

  final String label;
  final TextEditingController controller;
  final String hint;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: AnjaneyaTypography.microLabel),
        const SizedBox(height: 6),
        TextField(
          controller: controller,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          style: AnjaneyaTypography.metricValue,
          decoration: InputDecoration(hintText: hint),
        ),
      ],
    );
  }
}
