import 'package:data_collector/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('PhraseCatalog parses legacy and timed dataset CSV formats', () {
    const legacyCsv =
        'phrase_id,phrase_text,category,duration_seconds\n'
        'P001,"Where is the pain?",symptom,4\n';
    const timedCsv =
        '\uFEFF"record_source","source_row_number","Sentence ID",'
        '"Sentence Text","Category","duration_seconds"\n'
        '"Metadata.md","1","1","Where is the hospital entrance?",'
        '"General hospital interactions","5"\n';

    final legacy = PhraseCatalog.parseCsv(legacyCsv);
    final timed = PhraseCatalog.parseCsv(timedCsv);

    expect(legacy, hasLength(1));
    expect(legacy.single.id, 'P001');
    expect(legacy.single.text, 'Where is the pain?');
    expect(legacy.single.category, 'symptom');
    expect(legacy.single.durationSeconds, 4);

    expect(timed, hasLength(1));
    expect(timed.single.id, '1');
    expect(timed.single.text, 'Where is the hospital entrance?');
    expect(timed.single.category, 'General hospital interactions');
    expect(timed.single.durationSeconds, 5);
  });

  testWidgets('shows participant setup screen', (WidgetTester tester) async {
    await tester.pumpWidget(const GhslCollectorApp());
    // Avoid pumpAndSettle: the loading state briefly shows an indeterminate
    // CircularProgressIndicator, which animates forever and would time out.
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }

    expect(find.text('GhSL Collector'), findsWidgets);
    expect(find.text('Participants'), findsOneWidget);
    expect(find.text('Register new participant'), findsOneWidget);
  });

  testWidgets('session summary fits at phone width', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(414, 896);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: SummaryView(
              logs: [],
              failures: [],
              elapsed: Duration(minutes: 1, seconds: 14),
              participantId: 'TO-001',
            ),
          ),
        ),
      ),
    );

    expect(find.text('Recorded clips'), findsOneWidget);
    expect(find.text('View saved clips'), findsOneWidget);
    expect(find.text('Share participant ZIP'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('test run summary cannot export practice recordings', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: SummaryView(
              logs: [],
              failures: [],
              elapsed: Duration(seconds: 12),
              participantId: 'TO-001',
              isTestRun: true,
            ),
          ),
        ),
      ),
    );

    expect(find.text('Practice complete'), findsOneWidget);
    expect(find.text('Share participant ZIP'), findsNothing);
    expect(find.textContaining('never included'), findsOneWidget);
  });

  testWidgets(
    'recording preview uses a light readable surface at phone width',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(360, 780);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final noteController = TextEditingController();
      addTearDown(noteController.dispose);

      await tester.pumpWidget(
        MaterialApp(
          home: RecordingStage(
            phase: RunPhase.preview,
            take: const PhraseTake(
              phrase: Phrase(
                id: 'P001',
                text: 'Where is the nearest clinic?',
                category: 'Healthcare',
                durationSeconds: 4,
              ),
              repetition: 1,
              phraseNumber: 1,
            ),
            queueIndex: 0,
            queueLength: 1,
            repetitions: 1,
            countdown: 5,
            remaining: 4,
            recordingDuration: 4,
            attemptNumber: 1,
            cameraController: null,
            participantId: 'TO-001',
            onPause: () {},
            onRecordPhrase: () {},
            onKeepTake: () {},
            onRetake: () {},
            onSkip: () {},
            noteController: noteController,
            isTestRun: false,
            phraseTextScale: 1,
            onPhraseTextScaleChanged: (_) {},
          ),
        ),
      );

      final scaffold = tester.widget<Scaffold>(find.byType(Scaffold));
      expect(scaffold.backgroundColor, const Color(0xFFF8F7F2));
      expect(find.text('Record phrase'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('participant form fits at phone width', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(360, 780);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      const ProviderScope(child: MaterialApp(home: HomeScreen())),
    );

    expect(find.text('Participant setup'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('session setup fits at phone width', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(360, 780);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final container = ProviderContainer();
    addTearDown(container.dispose);
    container.read(sessionControllerProvider.notifier).state = AsyncData(
      SessionState(
        participant: Participant(
          id: 'TO-001',
          name: 'Test Okai',
          age: 30,
          gender: 'Female',
          region: 'Greater Accra',
          city: 'Accra',
          town: '',
          dominantHand: 'Right',
          yearsSigning: 2,
          consentVersion: 'v1',
          consentAt: DateTime.now(),
        ),
      ),
    );

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(home: SessionSetupScreen()),
      ),
    );
    // The catalog intentionally uses real asynchronous storage. This test
    // verifies the phone-width shell in both loading and loaded states without
    // depending on filesystem timing from earlier tests.
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }

    expect(find.text('Session setup'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  test(
    'selectExistingParticipant sets participant without starting a checkpoint',
    () async {
      final container = ProviderContainer();
      addTearDown(container.dispose);
      final existing = Participant(
        id: 'TO-002',
        name: 'Existing Person',
        age: 40,
        gender: 'Male',
        region: 'Ashanti',
        city: 'Kumasi',
        town: '',
        dominantHand: 'Left',
        yearsSigning: 5,
        consentVersion: 'v1',
        consentAt: DateTime.now(),
      );

      final notifier = container.read(sessionControllerProvider.notifier);
      notifier.state = const AsyncData(SessionState());
      notifier.selectExistingParticipant(existing);

      final state = container.read(sessionControllerProvider).requireValue;
      expect(state.participant?.id, 'TO-002');
      expect(state.hasCheckpoint, isFalse);
    },
  );
}
