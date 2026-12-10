import 'package:anjaneya_mobile/core/database/app_database.dart';
import 'package:anjaneya_mobile/features/workouts/muscle_sculpt_3d.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

WorkoutSet _set(String name, {int id = 1}) {
  return WorkoutSet(
    id: id,
    loggedDate: '2026-12-10',
    exerciseName: name,
    setNumber: 1,
    weightKg: 60,
    reps: 8,
    isEdited: false,
    createdAt: DateTime(2026, 12, 10, 8),
  );
}

void main() {
  group('MuscleVolumeMapper', () {
    test('maps push, pull, and leg exercises to expected muscle groups', () {
      final push = MuscleVolumeMapper.fromSets([_set('Barbell Bench Press')]);
      expect(push[MuscleGroup.chest], greaterThan(0.5));
      expect(push[MuscleGroup.triceps], greaterThan(0.3));
      expect(push[MuscleGroup.shoulders], greaterThan(0.3));

      final pull = MuscleVolumeMapper.fromSets([_set('Lat Pulldown')]);
      expect(pull[MuscleGroup.back], greaterThan(0.5));
      expect(pull[MuscleGroup.biceps], greaterThan(0.3));

      final legs = MuscleVolumeMapper.fromSets([_set('Barbell Back Squat')]);
      expect(legs[MuscleGroup.quads], greaterThan(0.5));
      expect(legs[MuscleGroup.hamstrings], greaterThan(0.3));
    });
  });

  testWidgets('MuscleSculpt3dCard rotates on drag and flips FRONT/BACK',
      (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Padding(
            padding: const EdgeInsets.all(16),
            child: MuscleSculpt3dCard(
              sets: [_set('Incline Dumbbell Press')],
            ),
          ),
        ),
      ),
    );

    expect(find.text('MUSCLE FOCUS'), findsOneWidget);
    expect(find.text('FRONT'), findsOneWidget);
    expect(find.textContaining('CHEST'), findsOneWidget);

    await tester.drag(find.byType(MuscleSculpt3dCard), const Offset(80, -10));
    await tester.pump();

    await tester.tap(find.text('FRONT'));
    await tester.pumpAndSettle();
    expect(find.text('BACK'), findsOneWidget);
  });
}
