import 'package:material_ui/material_ui.dart';

import '../../core/database/app_database.dart';
import '../../core/services/app_controller.dart';
import '../../core/theme/anjaneya_tokens.dart';
import '../../core/theme/anjaneya_widgets.dart';
import '../../core/theme/date_formatters.dart';

/// Opens the `Edit Workout Set` bottom sheet (`08-edit-workout-set.png`, `FR-12`).
Future<void> showEditWorkoutSetSheet(
  BuildContext context, {
  required WorkoutSet workoutSet,
}) {
  final controller = AppScope.of(context);
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AnjaneyaColors.surfaceElevated,
    builder: (sheetCtx) => AppScope(
      controller: controller,
      child: _WorkoutSetSheet(existing: workoutSet),
    ),
  );
}

/// Opens the `Add Workout Set` bottom sheet for manual logging of a new exercise
/// or an additional set on an existing exercise.
Future<void> showAddWorkoutSetSheet(
  BuildContext context, {
  String? prefillExercise,
  int initialSetNumber = 1,
  double? prefillWeightKg,
  int? prefillReps,
}) {
  final controller = AppScope.of(context);
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AnjaneyaColors.surfaceElevated,
    builder: (sheetCtx) => AppScope(
      controller: controller,
      child: _WorkoutSetSheet(
        prefillExercise: prefillExercise,
        initialSetNumber: initialSetNumber,
        prefillWeightKg: prefillWeightKg,
        prefillReps: prefillReps,
      ),
    ),
  );
}

class _WorkoutSetSheet extends StatefulWidget {
  const _WorkoutSetSheet({
    this.existing,
    this.prefillExercise,
    this.initialSetNumber = 1,
    this.prefillWeightKg,
    this.prefillReps,
  });

  final WorkoutSet? existing;
  final String? prefillExercise;
  final int initialSetNumber;
  final double? prefillWeightKg;
  final int? prefillReps;

  @override
  State<_WorkoutSetSheet> createState() => _WorkoutSetSheetState();
}

class _WorkoutSetSheetState extends State<_WorkoutSetSheet> {
  late final TextEditingController _exerciseController;
  late final TextEditingController _weightController;
  late final TextEditingController _repsController;
  late final TextEditingController _setNumberController;
  bool _isBodyweight = false;
  String? _error;

  bool get _isEditing => widget.existing != null;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    final initialWeight = e?.weightKg ?? widget.prefillWeightKg;
    _isBodyweight = initialWeight != null && initialWeight == 0;
    _exerciseController = TextEditingController(
      text: e?.exerciseName ?? widget.prefillExercise ?? '',
    );
    _weightController = TextEditingController(
      text: _isBodyweight
          ? '0'
          : initialWeight != null
              ? AnjaneyaFormatters.compactNumber(initialWeight)
              : '',
    );
    _repsController = TextEditingController(
      text: e != null
          ? e.reps.toString()
          : widget.prefillReps != null
              ? widget.prefillReps.toString()
              : '',
    );
    _setNumberController = TextEditingController(
      text: (e?.setNumber ?? widget.initialSetNumber).toString(),
    );
  }

  @override
  void dispose() {
    _exerciseController.dispose();
    _weightController.dispose();
    _repsController.dispose();
    _setNumberController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final name = _exerciseController.text.trim();
    final weight = _isBodyweight
        ? 0.0
        : double.tryParse(_weightController.text.trim());
    final reps = int.tryParse(_repsController.text.trim());
    final setNum = int.tryParse(_setNumberController.text.trim()) ??
        widget.initialSetNumber;

    if (name.isEmpty) {
      setState(() => _error = 'Enter an exercise name.');
      return;
    }
    if (weight == null || weight < 0) {
      setState(() => _error = 'Enter a valid weight in kg.');
      return;
    }
    if (reps == null || reps <= 0) {
      setState(() => _error = 'Enter a positive rep count.');
      return;
    }

    final controller = AppScope.of(context);
    if (_isEditing) {
      await controller.db.updateWorkoutSet(
        id: widget.existing!.id,
        exerciseName: name,
        setNumber: setNum > 0 ? setNum : 1,
        weightKg: weight,
        reps: reps,
      );
    } else {
      await controller.db.insertManualWorkoutSet(
        loggedDate: controller.selectedDateKey,
        exerciseName: name,
        setNumber: setNum > 0 ? setNum : 1,
        weightKg: weight,
        reps: reps,
      );
    }
    if (mounted) Navigator.of(context).pop();
  }

  Future<void> _delete() async {
    final e = widget.existing;
    if (e == null) return;
    final controller = AppScope.of(context);
    await controller.db.deleteWorkoutSet(e.id);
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
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    _isEditing ? 'EDIT SET' : 'ADD SET',
                    style: AnjaneyaTypography.displayTitle,
                  ),
                  Text(
                    'Set ${_setNumberController.text}',
                    style: AnjaneyaTypography.bodyMuted.copyWith(
                      fontFeatures: AnjaneyaTypography.tabular,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AnjaneyaSpace.lg),
              const Text('EXERCISE NAME', style: AnjaneyaTypography.microLabel),
              const SizedBox(height: AnjaneyaSpace.xs),
              TextField(
                controller: _exerciseController,
                textCapitalization: TextCapitalization.words,
                style: AnjaneyaTypography.body,
                decoration: const InputDecoration(
                  hintText: 'e.g. Incline Dumbbell Press',
                ),
              ),
              const SizedBox(height: AnjaneyaSpace.md),
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'WEIGHT (KG)',
                          style: AnjaneyaTypography.microLabel,
                        ),
                        const SizedBox(height: AnjaneyaSpace.xs),
                        TextField(
                          controller: _weightController,
                          enabled: !_isBodyweight,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          style: AnjaneyaTypography.metricValue.copyWith(
                            fontSize: 16,
                            color: _isBodyweight
                                ? AnjaneyaColors.textMuted
                                : AnjaneyaColors.textPrimary,
                          ),
                          decoration: InputDecoration(
                            hintText: _isBodyweight ? 'Bodyweight' : '60',
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: AnjaneyaSpace.sm),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'REPS',
                          style: AnjaneyaTypography.microLabel,
                        ),
                        const SizedBox(height: AnjaneyaSpace.xs),
                        TextField(
                          controller: _repsController,
                          keyboardType: TextInputType.number,
                          style: AnjaneyaTypography.metricValue.copyWith(
                            fontSize: 16,
                          ),
                          decoration: const InputDecoration(hintText: '10'),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: AnjaneyaSpace.sm),
                  SizedBox(
                    width: 68,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'SET #',
                          style: AnjaneyaTypography.microLabel,
                        ),
                        const SizedBox(height: AnjaneyaSpace.xs),
                        TextField(
                          controller: _setNumberController,
                          keyboardType: TextInputType.number,
                          style: AnjaneyaTypography.metricValue.copyWith(
                            fontSize: 16,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AnjaneyaSpace.sm),
              Align(
                alignment: Alignment.centerLeft,
                child: FilterChip(
                  label: const Text('Bodyweight'),
                  selected: _isBodyweight,
                  selectedColor: AnjaneyaColors.accentTint,
                  checkmarkColor: AnjaneyaColors.accent,
                  side: BorderSide(
                    color: _isBodyweight
                        ? AnjaneyaColors.accent
                        : AnjaneyaColors.border,
                  ),
                  labelStyle: AnjaneyaTypography.body.copyWith(
                    fontSize: 12.5,
                    color: _isBodyweight
                        ? AnjaneyaColors.accent
                        : AnjaneyaColors.textSecondary,
                  ),
                  onSelected: (selected) {
                    setState(() {
                      _isBodyweight = selected;
                      if (selected) {
                        _weightController.text = '0';
                      } else if (_weightController.text.trim() == '0') {
                        _weightController.clear();
                      }
                    });
                  },
                ),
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
                      'Delete Set',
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
                      label: _isEditing ? 'Save' : 'Add Set',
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
