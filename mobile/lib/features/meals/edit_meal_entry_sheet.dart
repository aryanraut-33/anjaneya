import 'package:material_ui/material_ui.dart';

import '../../core/database/app_database.dart';
import '../../core/services/app_controller.dart';
import '../../core/theme/anjaneya_tokens.dart';
import '../../core/theme/anjaneya_widgets.dart';
import '../../core/theme/date_formatters.dart';

/// Opens the inline edit/delete bottom sheet for an existing meal item (`FR-12`).
Future<void> showEditMealEntrySheet(
  BuildContext context, {
  required DietEntry entry,
}) {
  final controller = AppScope.of(context);
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AnjaneyaColors.surfaceElevated,
    builder: (sheetCtx) => AppScope(
      controller: controller,
      child: _MealEntrySheet(existing: entry),
    ),
  );
}

/// Opens the manual `Add Meal Item` bottom sheet (with 1-tap Personal Staple shortcuts).
Future<void> showAddMealEntrySheet(
  BuildContext context, {
  String initialSlot = 'breakfast',
}) {
  final controller = AppScope.of(context);
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AnjaneyaColors.surfaceElevated,
    builder: (sheetCtx) => AppScope(
      controller: controller,
      child: _MealEntrySheet(initialSlot: initialSlot),
    ),
  );
}

class _MealEntrySheet extends StatefulWidget {
  const _MealEntrySheet({
    this.existing,
    this.initialSlot = 'breakfast',
  });

  final DietEntry? existing;
  final String initialSlot;

  @override
  State<_MealEntrySheet> createState() => _MealEntrySheetState();
}

class _MealEntrySheetState extends State<_MealEntrySheet> {
  static const List<String> _slots = ['breakfast', 'lunch', 'snacks', 'dinner'];

  late String _mealSlot;
  late final TextEditingController _nameController;
  late final TextEditingController _qtyController;
  late final TextEditingController _kcalController;
  late final TextEditingController _proteinController;
  late final TextEditingController _carbsController;
  late final TextEditingController _fatController;
  String? _error;

  bool get _isEditing => widget.existing != null;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    final rawSlot = (e?.mealSlot ?? widget.initialSlot).toLowerCase();
    _mealSlot = _slots.contains(rawSlot) ? rawSlot : 'snacks';
    _nameController = TextEditingController(text: e?.itemName ?? '');
    _qtyController = TextEditingController(text: e?.quantityLabel ?? '1 serving');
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
    _nameController.dispose();
    _qtyController.dispose();
    _kcalController.dispose();
    _proteinController.dispose();
    _carbsController.dispose();
    _fatController.dispose();
    super.dispose();
  }

  void _applyStaple(PersonalStapleRecord staple) {
    setState(() {
      _nameController.text = staple.canonicalName;
      _qtyController.text = staple.defaultQuantity;
      _kcalController.text = AnjaneyaFormatters.compactNumber(staple.kcal);
      _proteinController.text =
          AnjaneyaFormatters.compactNumber(staple.proteinG);
      _carbsController.text = AnjaneyaFormatters.compactNumber(staple.carbsG);
      _fatController.text = AnjaneyaFormatters.compactNumber(staple.fatG);
      _error = null;
    });
  }

  Future<void> _save() async {
    final name = _nameController.text.trim();
    final qty = _qtyController.text.trim();
    final kcal = double.tryParse(_kcalController.text.trim());
    final protein = double.tryParse(_proteinController.text.trim()) ?? 0;
    final carbs = double.tryParse(_carbsController.text.trim()) ?? 0;
    final fat = double.tryParse(_fatController.text.trim()) ?? 0;

    if (name.isEmpty) {
      setState(() => _error = 'Enter a food item name.');
      return;
    }
    if (kcal == null || kcal < 0 || protein < 0 || carbs < 0 || fat < 0) {
      setState(() => _error = 'Enter valid non-negative numbers for macros.');
      return;
    }

    final controller = AppScope.of(context);
    if (_isEditing) {
      await controller.db.updateDietEntry(
        id: widget.existing!.id,
        mealSlot: _mealSlot,
        itemName: name,
        quantityLabel: qty.isEmpty ? '1 serving' : qty,
        kcal: kcal,
        proteinG: protein,
        carbsG: carbs,
        fatG: fat,
      );
    } else {
      await controller.db.insertManualDietEntry(
        loggedDate: controller.selectedDateKey,
        mealSlot: _mealSlot,
        itemName: name,
        quantityLabel: qty.isEmpty ? '1 serving' : qty,
        kcal: kcal,
        proteinG: protein,
        carbsG: carbs,
        fatG: fat,
      );
    }
    if (mounted) Navigator.of(context).pop();
  }

  Future<void> _delete() async {
    final e = widget.existing;
    if (e == null) return;
    final controller = AppScope.of(context);
    await controller.db.deleteDietEntry(e.id);
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final controller = AppScope.of(context);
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
              Text(
                _isEditing ? 'EDIT MEAL ITEM' : 'ADD MEAL',
                style: AnjaneyaTypography.displayTitle,
              ),
              const SizedBox(height: AnjaneyaSpace.md),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final slot in _slots)
                    ChoiceChip(
                      label: Text(slot.toUpperCase()),
                      selected: _mealSlot == slot,
                      showCheckmark: false,
                      selectedColor: AnjaneyaColors.accentTint,
                      backgroundColor: AnjaneyaColors.background,
                      side: BorderSide(
                        color: _mealSlot == slot
                            ? AnjaneyaColors.accent
                            : AnjaneyaColors.hairline,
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
              if (!_isEditing)
                StreamBuilder<List<PersonalStapleRecord>>(
                  stream: controller.db.watchPersonalStaples(),
                  builder: (context, snap) {
                    final staples = snap.data ?? const <PersonalStapleRecord>[];
                    if (staples.isEmpty) return const SizedBox.shrink();
                    return Padding(
                      padding: const EdgeInsets.only(top: AnjaneyaSpace.md),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'QUICK FILL FROM STAPLES',
                            style: AnjaneyaTypography.microLabel,
                          ),
                          const SizedBox(height: 6),
                          SizedBox(
                            height: 34,
                            child: ListView.separated(
                              scrollDirection: Axis.horizontal,
                              itemCount: staples.length,
                              separatorBuilder: (_, _) =>
                                  const SizedBox(width: 8),
                              itemBuilder: (context, i) => ActionChip(
                                label: Text(staples[i].triggerPhrase),
                                backgroundColor: AnjaneyaColors.background,
                                side: const BorderSide(
                                  color: AnjaneyaColors.hairline,
                                ),
                                labelStyle:
                                    AnjaneyaTypography.bodyMuted.copyWith(
                                  color: AnjaneyaColors.accent,
                                  fontSize: 12,
                                ),
                                onPressed: () => _applyStaple(staples[i]),
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              const SizedBox(height: AnjaneyaSpace.md),
              const Text('ITEM NAME', style: AnjaneyaTypography.microLabel),
              const SizedBox(height: 6),
              TextField(
                controller: _nameController,
                textCapitalization: TextCapitalization.words,
                style: AnjaneyaTypography.body,
                decoration: const InputDecoration(hintText: 'e.g. Paneer Bhurji'),
              ),
              const SizedBox(height: AnjaneyaSpace.sm),
              const Text('QUANTITY', style: AnjaneyaTypography.microLabel),
              const SizedBox(height: 6),
              TextField(
                controller: _qtyController,
                style: AnjaneyaTypography.body,
                decoration: const InputDecoration(hintText: 'e.g. 150 g'),
              ),
              const SizedBox(height: AnjaneyaSpace.sm),
              Row(
                children: [
                  Expanded(
                    child: _MacroField(
                      label: 'KCAL',
                      controller: _kcalController,
                      hint: '320',
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _MacroField(
                      label: 'PROTEIN (G)',
                      controller: _proteinController,
                      hint: '24',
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
                      hint: '12',
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _MacroField(
                      label: 'FAT (G)',
                      controller: _fatController,
                      hint: '18',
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
              if (_isEditing) ...[
                const SizedBox(height: AnjaneyaSpace.sm),
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton.icon(
                    onPressed: _delete,
                    icon: const Icon(
                      Icons.delete_outline,
                      size: 17,
                      color: AnjaneyaColors.danger,
                    ),
                    label: const Text(
                      'Delete Item',
                      style: TextStyle(color: AnjaneyaColors.danger),
                    ),
                  ),
                ),
              ] else
                const SizedBox(height: AnjaneyaSpace.md),
              const SizedBox(height: AnjaneyaSpace.xs),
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
                      label: _isEditing ? 'Save' : 'Add Meal',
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
  const _MacroField({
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
