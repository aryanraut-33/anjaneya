import 'package:anjaneya_mobile/main.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('BenchmarkScreen loads bundled 20-phrase corpus and passes 20/20', (WidgetTester tester) async {
    await tester.pumpWidget(const AnjaneyaApp());
    await tester.pumpAndSettle();

    expect(find.text('ANJANEYA • GEMMA 4 E2B BENCHMARK'), findsOneWidget);
    expect(find.textContaining('Loaded 20 corpus phrases'), findsOneWidget);

    await tester.tap(find.text('RUN 20-PHRASE TEST'));
    await tester.pumpAndSettle();

    expect(find.text('SCORE: 20 / 20'), findsOneWidget);
  });
}
