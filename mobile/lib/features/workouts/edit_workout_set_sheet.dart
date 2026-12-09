import 'package:material_ui/material_ui.dart';

import '../../core/database/app_database.dart';
import '../../core/services/app_controller.dart';
import '../../core/theme/anjaneya_tokens.dart';
import '../../core/theme/anjaneya_widgets.dart';
import '../../core/theme/date_formatters.dart';

/// Opens the locked Figma `Edit Workout Set` bottom sheet (`08-edit-workout-set.png`, `FR-12`).
Future<void> showEditWorkoutSetSheet(
  BuildContext context, {
  required WorkoutSet workoutSet,
}) {
  final controller = AppScope.of(context);
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AnjaneyaColors.surface,
    builder: (sheetCtx) => AppScope(
      controller: controller,
      child: _EditWorkoutSetSheet(workoutSet: workoutSet),
    ),
  );
}

class _EditWorkoutSetSheet extends StatefulWidget {
  const _EditWorkoutSetSheet({required this.workoutSet});

  final WorkoutSet workoutSet;

  @override
  State<_EditWorkoutSetSheet> createState() => _EditWorkoutSetSheetState();
}

class _EditWorkoutSetSheetState extends State<_EditWorkoutSetSheet> {
  late final TextEditingController _exerciseController;
  late final TextEditingController _weightController;
  late final TextEditingController _repsController;
  late final TextEditingController _setNumberController;
  String? _error;

  @override
  void initState() {
    super.initState();
    _exerciseController =
        TextEditingController(text: widget.workoutSet.exerciseName);
    _weightController = TextEditingController(
      text: AnjaneyaFormatters.compactNumber(widget.workoutSet.weightKg),
    );
    _repsController =
        TextEditingController(text: widget.workoutSet.reps.toString());
    _setNumberController =
        TextEditingController(text: widget.workoutSet.setNumber.toString());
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
    final weight = double.tryParse(_weightController.text.trim());
    final reps = int.tryParse(_repsController.text.trim());
    final setNum = int.tryParse(_setNumberController.text.trim()) ??
        widget.workoutSet.setNumber;

    if (name.isEmpty) {
      setState(() => _error = 'Exercise name cannot be empty.');
      return;
    }
    if (weight == null || weight < 0) {
      setState(() => _error = 'Enter a valid non-negative weight in kg.');
      return;
    }
    if (reps == null || reps <= 0) {
      setState(() => _error = 'Enter a valid positive rep count.');
      return;
    }

    final controller = AppScope.of(context);
    await controller.db.updateWorkoutSet(
      id: widget.workoutSet.id,
      exerciseName: name,
      setNumber: setNum > 0 ? setNum : 1,
      weightKg: weight,
      reps: reps,
    );
    if (mounted) Navigator.of(context).pop();
  }

  Future<void> _delete() async {
    final controller = AppScope.of(context);
    await controller.db.deleteWorkoutSet(widget.workoutSet.id);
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
                  const Text(
                    'EDIT SET',
                    style: AnjaneyaTypography.displayTitle,
                  ),
                  Text(
                    'Set ${widget.workoutSet.setNumber}',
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
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          style: AnjaneyaTypography.metricValue.copyWith(
                            fontSize: 18,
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
                            fontSize: 18,
                          ),
                        ),
                      ],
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
                    'Delete Set',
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
