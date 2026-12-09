import 'package:anjaneya_mobile/features/benchmark/benchmark_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets(
    'BenchmarkScreen loads bundled 20-phrase corpus and passes 20/20',
    (WidgetTester tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData.dark(useMaterial3: true),
          home: const BenchmarkScreen(),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('ANJANEYA • OFFLINE AI BENCHMARK'), findsOneWidget);
      expect(find.text('LIVE STT SPIKE'), findsOneWidget);
      expect(find.text('HOLD TO SPEAK (30s CAP)'), findsOneWidget);

      // Switch to 20-Phrase LLM tab and exercise Dry-Run path
      await tester.tap(find.text('20-PHRASE LLM'));
      await tester.pumpAndSettle();

      expect(find.textContaining('Loaded 20 corpus phrases'), findsOneWidget);

      // Switch off Native .litertlm toggle in headless widget test to exercise Dry-Run path
      await tester.tap(find.byType(Switch).first);
      await tester.pumpAndSettle();

      await tester.tap(find.text('RUN 20-PHRASE TEST'));
      await tester.pumpAndSettle();

      expect(find.text('SCORE: 20 / 20'), findsOneWidget);
    },
  );
}
