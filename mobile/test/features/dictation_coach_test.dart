import 'package:anjaneya_mobile/features/capture/dictation_coach.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('DictationCoach', () {
    test('provides all 4 idle template examples', () {
      expect(DictationCoach.examples.length, 4);
      expect(
        DictationCoach.examples.map((e) => e.label).toList(),
        ['WORKOUT', 'BODYWEIGHT', 'STAPLE', 'MEAL'],
      );
    });

    test('suggests missing set number for workout phrasing', () {
      final hint = DictationCoach.suggestFix('bench press 60 kg 8 reps');
      expect(hint, contains('Missing set number'));
    });

    test('suggests missing weight or bodyweight for workout phrasing', () {
      final hint = DictationCoach.suggestFix('squat set 1 20 reps');
      expect(hint, contains('bodyweight'));
    });

    test('suggests missing reps for workout phrasing', () {
      final hint = DictationCoach.suggestFix('bench press set 1 60 kg');
      expect(hint, contains('Add reps'));
    });

    test('suggests adding meal slot when food is spoken without slot', () {
      final hint = DictationCoach.suggestFix('had 2 chapati and paneer');
      expect(hint, contains('Start with meal time'));
    });

    test('suggests food and quantity when only meal slot is spoken', () {
      final hint = DictationCoach.suggestFix('breakfast today');
      expect(hint, contains('Say food & quantity'));
    });

    test('handles empty or single-word speech cleanly', () {
      expect(DictationCoach.suggestFix(''), contains('Nothing heard'));
      expect(DictationCoach.suggestFix('hello'), contains('Too short'));
    });
  });
}
