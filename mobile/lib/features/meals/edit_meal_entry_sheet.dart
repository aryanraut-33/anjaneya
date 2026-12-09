import 'package:material_ui/material_ui.dart';

import '../../core/database/app_database.dart';
import '../../core/services/app_controller.dart';
import '../../core/theme/anjaneya_tokens.dart';
import '../../core/theme/anjaneya_widgets.dart';
import '../../core/theme/date_formatters.dart';

/// Inline edit/delete bottom sheet for a logged meal item (`FR-12`).
Future<void> showEditMealEntrySheet(
  BuildContext context, {
  required DietEntry entry,
}) {
  final controller = AppScope.of(context);
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AnjaneyaColors.surface,
    builder: (sheetCtx) => AppScope(
      controller: controller,
      child: _EditMealEntrySheet(entry: entry),
    ),
  );
}

class _EditMealEntrySheet extends StatefulWidget {
  const _EditMealEntrySheet({required this.entry});

  final DietEntry entry;

  @override
  State<_EditMealEntrySheet> createState() => _EditMealEntrySheetState();
}

class _EditMealEntrySheetState extends State<_EditMealEntrySheet> {
  static const List<String> _slots = ['breakfast', 'lunch', 'snacks', 'dinner'];

  late String _mealSlot;
  late final TextEditingController _nameController;
  late final TextEditingController _qtyController;
  late final TextEditingController _kcalController;
  late final TextEditingController _proteinController;
  late final TextEditingController _carbsController;
  late final TextEditingController _fatController;
  String? _error;

  @override
  void initState() {
    super.initState();
    _mealSlot = _slots.contains(widget.entry.mealSlot.toLowerCase())
        ? widget.entry.mealSlot.toLowerCase()
        : 'snacks';
    _nameController = TextEditingController(text: widget.entry.itemName);
    _qtyController = TextEditingController(text: widget.entry.quantityLabel);
    _kcalController = TextEditingController(
      text: AnjaneyaFormatters.compactNumber(widget.entry.kcal),
    );
    _proteinController = TextEditingController(
      text: AnjaneyaFormatters.compactNumber(widget.entry.proteinG),
    );
    _carbsController = TextEditingController(
      text: AnjaneyaFormatters.compactNumber(widget.entry.carbsG),
    );
    _fatController = TextEditingController(
      text: AnjaneyaFormatters.compactNumber(widget.entry.fatG),
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _qtyController.dispose();
    _kcalController.dispose();
    _proteinController.dispose();
    _carbsController.dispose();
    _fatController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final name = _nameController.text.trim();
    final qty = _qtyController.text.trim();
    final kcal = double.tryParse(_kcalController.text.trim());
    final protein = double.tryParse(_proteinController.text.trim());
    final carbs = double.tryParse(_carbsController.text.trim());
    final fat = double.tryParse(_fatController.text.trim());

    if (name.isEmpty) {
      setState(() => _error = 'Food item name cannot be empty.');
      return;
    }
    if (kcal == null ||
        protein == null ||
        carbs == null ||
        fat == null ||
        kcal < 0 ||
        protein < 0 ||
        carbs < 0 ||
        fat < 0) {
      setState(() => _error = 'Enter valid non-negative numbers for macros.');
      return;
    }

    final controller = AppScope.of(context);
    await controller.db.updateDietEntry(
      id: widget.entry.id,
      mealSlot: _mealSlot,
      itemName: name,
      quantityLabel: qty.isEmpty ? '1 serving' : qty,
      kcal: kcal,
      proteinG: protein,
      carbsG: carbs,
      fatG: fat,
    );
    if (mounted) Navigator.of(context).pop();
  }

  Future<void> _delete() async {
    final controller = AppScope.of(context);
    await controller.db.deleteDietEntry(widget.entry.id);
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
              const Text('EDIT MEAL ITEM', style: AnjaneyaTypography.displayTitle),
              const SizedBox(height: AnjaneyaSpace.md),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final slot in _slots)
                    ChoiceChip(
                      label: Text(slot.toUpperCase()),
                      selected: _mealSlot == slot,
                      selectedColor: AnjaneyaColors.accentTint,
                      backgroundColor: AnjaneyaColors.background,
                      side: BorderSide(
                        color: _mealSlot == slot
                            ? AnjaneyaColors.accent
                            : AnjaneyaColors.border,
                      ),
                      labelStyle: AnjaneyaTypography.microLabel.copyWith(
                        color: _mealSlot == slot
                            ? AnjaneyaColors.accent
                            : AnjaneyaColors.textSecondary,
                      ),
                      onSelected: (_) => setState(() => _mealSlot = slot),
                    ),
                ],
              ),
              const SizedBox(height: AnjaneyaSpace.md),
              const Text('ITEM NAME', style: AnjaneyaTypography.microLabel),
              const SizedBox(height: 6),
              TextField(
                controller: _nameController,
                style: AnjaneyaTypography.body,
              ),
              const SizedBox(height: AnjaneyaSpace.sm),
              const Text('QUANTITY', style: AnjaneyaTypography.microLabel),
              const SizedBox(height: 6),
              TextField(
                controller: _qtyController,
                style: AnjaneyaTypography.body,
              ),
              const SizedBox(height: AnjaneyaSpace.sm),
              Row(
                children: [
                  Expanded(
                    child: _MacroField(
                      label: 'KCAL',
                      controller: _kcalController,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _MacroField(
                      label: 'PROTEIN (G)',
                      controller: _proteinController,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AnjaneyaSpace.sm),
              Row(
                children: [
                  Expanded(
                    child: _MacroField(
                      label: 'CARBS (G)',
                      controller: _carbsController,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _MacroField(
                      label: 'FAT (G)',
                      controller: _fatController,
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
                    'Delete Item',
                    style: TextStyle(color: AnjaneyaColors.danger),
                  ),
                ),
              ),
              const SizedBox(height: AnjaneyaSpace.sm),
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
                      label: 'Save',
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

class _MacroField extends StatelessWidget {
  const _MacroField({required this.label, required this.controller});

  final String label;
  final TextEditingController controller;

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
        ),
      ],
    );
  }
}
