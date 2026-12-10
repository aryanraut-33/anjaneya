import 'dart:typed_data';

import 'package:anjaneya_mobile/ai/gemma_engine_service.dart';
import 'package:anjaneya_mobile/core/database/app_database.dart';
import 'package:anjaneya_mobile/core/services/app_controller.dart';
import 'package:anjaneya_mobile/features/queue/extraction_queue_service.dart';
import 'package:anjaneya_mobile/features/timer/rest_timer_controller.dart';
import 'package:anjaneya_mobile/main.dart';
import 'package:anjaneya_mobile/stt/local_stt_service.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

class _FakeSttService implements LocalSttService {
  bool _initialized = false;
  SttModelConfig? _config;

  @override
  bool get isInitialized => _initialized;

  @override
  SttModelConfig? get activeConfig => _config;

  @override
  Future<void> initialize(SttModelConfig config) async {
    _config = config;
    _initialized = true;
  }

  @override
  Future<SttTranscriptionResult> transcribePcm16(
    Uint8List pcm16Bytes, {
    int sampleRate = 16000,
  }) async {
    return const SttTranscriptionResult(
      text: 'barbell bench press set 1 60 kg 8 reps',
      latencyMs: 320,
      audioDurationMs: 2100,
      modelLabel: 'Whisper Base EN (int8)',
    );
  }

  @override
  Future<void> dispose() async {
    _initialized = false;
  }
}

AppController _createTestController({DateTime? date}) {
  return AppController(
    database: AppDatabase(NativeDatabase.memory()),
    sttService: _FakeSttService(),
    llmBackend: DryRunCorpusLlmBackend(),
    restAlertSink: const NoopRestAlertSink(),
    initialDate: date ?? DateTime(2026, 12, 6),
    autoDiscoverModels: false,
  );
}

void _setPhoneViewport(WidgetTester tester) {
  tester.view.physicalSize = const Size(390, 884);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(() {
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });
}

Future<void> _unmountAndDispose(
  WidgetTester tester,
  AppController controller,
) async {
  await tester.pumpWidget(const SizedBox.shrink());
  await tester.pump(const Duration(milliseconds: 20));
  controller.dispose();
  await tester.pump(const Duration(milliseconds: 20));
}

void main() {
  testWidgets(
    'Splash screen transitions smoothly into AnjaneyaShell',
    (tester) async {
      _setPhoneViewport(tester);
      final controller = _createTestController();

      await tester.pumpWidget(
        AnjaneyaApp(controller: controller, showSplash: true),
      );
      await tester.pump(const Duration(milliseconds: 200));

      // Splash is visible before duration finishes
      expect(find.byKey(const ValueKey('splash')), findsOneWidget);

      // Advance past splash duration + fade transition
      await tester.pump(const Duration(milliseconds: 1700));
      await tester.pumpAndSettle();

      expect(find.text('ANJANEYA'), findsOneWidget);

      await _unmountAndDispose(tester, controller);
    },
  );

  testWidgets(
    'Shell navigates all 4 tabs, opens Log & Rest, and starts 75s/100s timers',
    (tester) async {
      _setPhoneViewport(tester);
      final controller = _createTestController();

      await tester.pumpWidget(
        AnjaneyaApp(controller: controller, showSplash: false),
      );
      await tester.pumpAndSettle();

      expect(find.text('ANJANEYA'), findsOneWidget);
      expect(find.text('7-DAY RHYTHM'), findsOneWidget);

      // Horizontal swipe from Home -> Workouts and back Workouts -> Home
      await tester.drag(find.byType(PageView), const Offset(-300, 0));
      await tester.pumpAndSettle();
      expect(find.text('WORKOUTS'), findsOneWidget);
      expect(controller.activeTabIndex, 1);

      await tester.drag(find.byType(PageView), const Offset(300, 0));
      await tester.pumpAndSettle();
      expect(find.text('ANJANEYA'), findsOneWidget);
      expect(controller.activeTabIndex, 0);

      await tester.tap(find.text('Workouts'));
      await tester.pumpAndSettle();
      expect(find.text('WORKOUTS'), findsOneWidget);

      await tester.tap(find.text('Meals'));
      await tester.pumpAndSettle();
      expect(find.text('MEALS & MACROS'), findsOneWidget);

      await tester.tap(find.text('Staples'));
      await tester.pumpAndSettle();
      expect(find.text('PERSONAL STAPLES'), findsOneWidget);

      await tester.tap(find.text('LOG'));
      await tester.pumpAndSettle();
      expect(find.text('LOG'), findsWidgets);
      expect(find.text('ALL PARSED'), findsNothing);
      expect(find.text('LOG & REST'), findsNothing);
      expect(find.text('HOLD TO DICTATE SET OR MEAL'), findsOneWidget);

      await tester.tap(find.text('75s'));
      await tester.pump(const Duration(milliseconds: 50));
      expect(controller.restTimer.activeMode, RestTimerMode.set75);
      expect(controller.restTimer.isRunning, isTrue);

      await tester.tap(find.text('100s'));
      await tester.pump(const Duration(milliseconds: 50));
      expect(controller.restTimer.activeMode, RestTimerMode.exercise100);
      expect(controller.restTimer.isRunning, isTrue);

      await tester.tap(find.byTooltip('Close Log'));
      await tester.pump(const Duration(milliseconds: 200));
      await tester.pump(const Duration(milliseconds: 250));
      expect(find.textContaining('EXERCISE RELAX · 01:'), findsOneWidget);

      await controller.restTimer.cancel();
      await tester.pumpAndSettle();

      await _unmountAndDispose(tester, controller);
    },
  );

  testWidgets(
    'Manual Add Exercise/Set and Manual Add Meal persist and support editing',
    (tester) async {
      _setPhoneViewport(tester);
      final date = DateTime(2026, 12, 6);
      final controller = _createTestController(date: date);

      await tester.pumpWidget(
        AnjaneyaApp(controller: controller, showSplash: false),
      );
      await tester.pumpAndSettle();

      // Add a workout set manually
      await tester.tap(find.text('Workouts'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('+ Add Exercise'));
      await tester.pumpAndSettle();
      expect(find.text('ADD SET'), findsOneWidget);

      await tester.enterText(
        find.byType(TextField).at(0),
        'Incline Dumbbell Press',
      );
      await tester.enterText(find.byType(TextField).at(1), '12.5');
      await tester.enterText(find.byType(TextField).at(2), '10');
      await tester.tap(find.text('Add Set').last);
      await tester.pumpAndSettle();

      expect(find.text('Incline Dumbbell Press'), findsOneWidget);
      expect(find.textContaining('12.5 kg'), findsOneWidget);

      // Edit the set inline (FR-12)
      await tester.tap(find.textContaining('Set 1'));
      await tester.pumpAndSettle();
      expect(find.text('EDIT SET'), findsOneWidget);
      await tester.enterText(find.byType(TextField).at(2), '12');
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(find.textContaining('12 reps'), findsOneWidget);

      // Add a meal manually
      await tester.tap(find.text('Meals'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('+ Add Meal'));
      await tester.pumpAndSettle();
      expect(find.text('ADD MEAL'), findsOneWidget);

      await tester.enterText(find.byType(TextField).at(0), 'Paneer Bhurji');
      await tester.enterText(find.byType(TextField).at(2), '320');
      await tester.enterText(find.byType(TextField).at(3), '24');
      await tester.enterText(find.byType(TextField).at(4), '8');
      await tester.enterText(find.byType(TextField).at(5), '20');
      await tester.ensureVisible(find.text('Add Meal'));
      await tester.tap(find.text('Add Meal'));
      await tester.pumpAndSettle();

      expect(find.text('320 kcal'), findsOneWidget);
      expect(find.textContaining('Paneer Bhurji'), findsOneWidget);

      await _unmountAndDispose(tester, controller);
    },
  );

  testWidgets(
    'Personal Staples CRUD (FR-11) and subtle Settings toggles persist',
    (tester) async {
      _setPhoneViewport(tester);
      final controller = _createTestController();

      await tester.pumpWidget(
        AnjaneyaApp(controller: controller, showSplash: false),
      );
      await tester.pumpAndSettle();

      // Add a Personal Staple
      await tester.tap(find.text('Staples'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('+ Add'));
      await tester.pumpAndSettle();

      expect(find.text('PERSONAL STAPLE'), findsOneWidget);
      await tester.enterText(find.byType(TextField).at(0), 'home chapati');
      await tester.enterText(
        find.byType(TextField).at(1),
        'Whole-wheat chapati',
      );
      await tester.enterText(find.byType(TextField).at(3), '110');
      await tester.enterText(find.byType(TextField).at(4), '3.2');
      await tester.enterText(find.byType(TextField).at(5), '20');
      await tester.enterText(find.byType(TextField).at(6), '2');

      await tester.ensureVisible(find.text('Save Staple'));
      await tester.tap(find.text('Save Staple'));
      await tester.pumpAndSettle();

      expect(find.text('home chapati'), findsOneWidget);
      expect(find.textContaining('110 kcal'), findsOneWidget);

      // Open subtle Settings from Home gear button and toggle Queue Mode
      await tester.tap(find.text('Home'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Settings and offline models'));
      await tester.pumpAndSettle();

      expect(find.text('SETTINGS'), findsOneWidget);
      expect(controller.queue.mode, QueueMode.autoProcess);
      await tester.tap(find.text('Auto-Process After Dictation'));
      await tester.pumpAndSettle();
      expect(controller.queue.mode, QueueMode.manualBatch);

      await _unmountAndDispose(tester, controller);
    },
  );
}
