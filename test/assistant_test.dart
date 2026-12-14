import 'dart:async';
import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:saran_portfolio/core/di/dependencies.dart';
import 'package:saran_portfolio/features/assistant/data/assistant_repositories.dart';
import 'package:saran_portfolio/features/assistant/domain/assistant_history.dart';
import 'package:saran_portfolio/features/assistant/domain/assistant_repository.dart';
import 'package:saran_portfolio/features/assistant/presentation/assistant_bloc.dart';
import 'package:saran_portfolio/features/assistant/presentation/assistant_dialog.dart';
import 'package:saran_portfolio/portfolio_app.dart';
import 'package:saran_portfolio/shared/network/connection_status.dart';

void main() {
  testWidgets('mode label follows failure, offline choice, and live recovery', (
    tester,
  ) async {
    final bloc = AssistantBloc(
      _OnceFailingRepository(),
      offlineRepository: const CuratedAssistantRepository(),
    );
    addTearDown(bloc.close);
    await tester.pumpWidget(
      BlocProvider.value(
        value: bloc,
        child: const MaterialApp(
          home: Scaffold(floatingActionButton: AssistantLauncher()),
        ),
      ),
    );
    await tester.tap(find.byTooltip('Ask Saro'));
    await tester.pumpAndSettle();
    final status = connectionStatus as ValueNotifier<bool>;
    addTearDown(() => status.value = true);
    status.value = false;
    await tester.pumpAndSettle();
    expect(find.text('Offline mode · Saved portfolio answers'), findsOneWidget);
    status.value = true;
    await tester.pumpAndSettle();
    expect(
      find.text('AI mode · Answers use verified portfolio facts'),
      findsOneWidget,
    );
    bloc.add(const AskAssistant('What are his skills?'));
    await tester.pumpAndSettle();
    expect(
      find.text('AI unavailable · Try again or use offline answers'),
      findsOneWidget,
    );
    await tester.tap(find.text('Try offline'));
    await tester.pumpAndSettle();
    expect(find.text('Offline mode · Saved portfolio answers'), findsOneWidget);
    bloc.add(const AskAssistant('What about BLoC?'));
    await tester.pumpAndSettle();
    expect(
      find.text('AI mode · Answers use verified portfolio facts'),
      findsOneWidget,
    );
  });

  testWidgets('mouse wheel can read older chat without bottom anchoring', (
    tester,
  ) async {
    final bloc = AssistantBloc(const CuratedAssistantRepository());
    addTearDown(bloc.close);
    for (var i = 0; i < 8; i++) {
      final completed = bloc.stream.firstWhere(
        (state) =>
            !state.busy &&
            state.turns.length == i + 1 &&
            state.turns.last.completed,
      );
      bloc.add(const AskAssistant('Explain RevoRacers'));
      await completed;
    }
    await tester.pumpWidget(
      BlocProvider.value(
        value: bloc,
        child: const MaterialApp(
          home: Scaffold(floatingActionButton: AssistantLauncher()),
        ),
      ),
    );
    await tester.tap(find.byTooltip('Ask Saro'));
    await tester.pumpAndSettle();
    final list = find.descendant(
      of: find.byType(Dialog),
      matching: find.byType(ListView),
    );
    final controller = tester.widget<ListView>(list).controller!;
    controller.jumpTo(controller.position.maxScrollExtent);
    await tester.pumpAndSettle();
    final bottom = controller.offset;
    await tester.sendEventToBinding(
      PointerScrollEvent(
        position: tester.getCenter(list),
        scrollDelta: const Offset(0, -450),
      ),
    );
    await tester.pumpAndSettle();
    expect(controller.offset, lessThan(bottom - 100));
    final reading = controller.offset;
    await tester.pump(const Duration(seconds: 1));
    expect(controller.offset, closeTo(reading, 1));
    await tester.sendEventToBinding(
      PointerScrollEvent(
        position: tester.getCenter(list),
        scrollDelta: const Offset(0, -10000),
      ),
    );
    await tester.pumpAndSettle();
    expect(controller.offset, closeTo(0, 1));
    controller.jumpTo(controller.position.maxScrollExtent);
    await tester.pumpAndSettle();
    expect(controller.offset, greaterThan(0));
    await tester.tap(find.byTooltip('New conversation'));
    await tester.pumpAndSettle();
    expect(bloc.state.turns, isEmpty);
    expect(controller.offset, closeTo(0, 1));
    expect(find.text('Hi, I’m Saro.').hitTestable(), findsOneWidget);
    controller.jumpTo(controller.position.maxScrollExtent);
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('New conversation'));
    await tester.pumpAndSettle();
    expect(controller.offset, closeTo(0, 1));
  });
  setUp(() {
    final dispatcher =
        TestWidgetsFlutterBinding.ensureInitialized().platformDispatcher;
    dispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(
      reduceMotion: true,
    );
    addTearDown(dispatcher.clearAccessibilityFeaturesTestValue);
  });

  test(
    'offline answers tolerate one typo in a recognized project name',
    () async {
      const repository = CuratedAssistantRepository();
      for (final (question, expected) in [
        ('Tell me about the Crypto Reserch App', 'crypto-research-app'),
        ('How does Offline Ntoes sync?', 'offline-notes-app'),
        ('Explain the Cryptto Research App', 'crypto-research-app'),
        ('Tell me about Offlina Notes', 'offline-notes-app'),
      ]) {
        expect(
          (await repository.answer(question, []).single).sourceId,
          expected,
        );
      }
    },
  );

  test('offline typo matching does not guess among several projects', () async {
    const repository = CuratedAssistantRepository();
    final ambiguous = await repository
        .answer('Was it Crypto Reserch or Offline Ntoes?', [])
        .single;
    expect(ambiguous.sourceId, isNull);
    expect(ambiguous.text, contains('Which project did you mean?'));
    expect(ambiguous.text, contains('Crypto Research App'));
    expect(ambiguous.text, contains('Offline Notes App'));

    final unrelated = await repository
        .answer('Who painted the Mona Lisa?', [])
        .single;
    expect(unrelated.sourceId, isNull);
    expect(unrelated.text, contains('saved answer offline'));

    final unsupported = await repository
        .answer('What salary did the Crypto Reserch App pay?', [])
        .single;
    expect(unsupported.sourceId, isNull);
  });

  test('curated contact answer follows the current public footer', () async {
    final parts = await const CuratedAssistantRepository()
        .answer('How can I contact Saran?', const [])
        .toList();
    expect(parts, hasLength(1));
    expect(parts.single.text, contains('mksaran0@gmail.com'));
    expect(parts.single.text, contains('9840795810'));
    expect(parts.single.text, contains('LinkedIn'));
  });

  test('accepts a validated stream only with a completion marker', () async {
    const headers = {'content-type': 'text/event-stream'};
    const part =
        'data: {"text":"Uses BLoC.","sourceId":"crypto-research-app"}\n\n';
    var drained = false;
    Stream<List<int>> responseBody() async* {
      yield utf8.encode('${part}data: [DONE]\n\n');
      drained = true;
    }

    final repo = WorkerAssistantRepository(
      Uri.parse('https://example.test/assistant'),
      createClient: () => MockClient.streaming(
        (_, _) async =>
            http.StreamedResponse(responseBody(), 200, headers: headers),
      ),
    );
    expect(await repo.answer('Question', []).single, (
      text: 'Uses BLoC.',
      sourceId: 'crypto-research-app',
    ));

    expect(drained, isTrue);

    final interrupted = WorkerAssistantRepository(
      Uri.parse('https://example.test/assistant'),
      createClient: () =>
          MockClient((_) async => http.Response(part, 200, headers: headers)),
    );
    await expectLater(
      interrupted.answer('Question', []),
      emitsInOrder([
        (text: 'Uses BLoC.', sourceId: 'crypto-research-app'),
        emitsError(isA<AssistantFailure>()),
      ]),
    );
  });

  test('maps transport failures and deadlines to safe client errors', () async {
    final endpoint = Uri.parse('https://example.test/assistant');
    final disconnected = WorkerAssistantRepository(
      endpoint,
      createClient: () => MockClient((_) async {
        throw http.ClientException('private networking details');
      }),
    );
    await expectLater(
      disconnected.answer('Question', []),
      emitsError(
        isA<AssistantFailure>().having(
          (failure) => failure.message,
          'message',
          startsWith('Could not connect'),
        ),
      ),
    );

    final stalled = WorkerAssistantRepository(
      endpoint,
      createClient: () => MockClient((_) => Completer<http.Response>().future),
    );
    await runZoned(
      () => expectLater(
        stalled.answer('Question', []),
        emitsError(
          isA<AssistantFailure>().having(
            (failure) => failure.message,
            'message',
            contains('too long'),
          ),
        ),
      ),
      zoneSpecification: ZoneSpecification(
        createTimer: (_, parent, zone, duration, callback) =>
            parent.createTimer(
              zone,
              duration == const Duration(seconds: 25)
                  ? Duration.zero
                  : duration,
              callback,
            ),
      ),
    );
  });

  test('distinguishes provider quota from a Worker rate limit', () async {
    for (final (body, expected) in [
      (
        '{"code":"assistant_provider_rate_limit","error":"internal quota details"}',
        'Live answers have reached the AI service’s rate limit.',
      ),
      ('{"error":"Try again shortly"}', 'Too many requests.'),
      ('not JSON', 'Too many requests.'),
    ]) {
      final repository = WorkerAssistantRepository(
        Uri.parse('https://example.test/assistant'),
        createClient: () => MockClient((_) async => http.Response(body, 429)),
      );
      await expectLater(
        repository.answer('Question', []),
        emitsError(
          isA<AssistantFailure>().having(
            (error) => error.message,
            'message',
            startsWith(expected),
          ),
        ),
      );
    }
  });

  test('retry replaces the failed turn and keeps one question', () async {
    final repository = _OnceFailingRepository();
    final bloc = AssistantBloc(repository);
    addTearDown(bloc.close);
    final failed = bloc.stream.firstWhere((state) => state.error != null);
    bloc.add(const AskAssistant('What is BLoC?'));
    await failed;

    final recovered = bloc.stream.firstWhere(
      (state) => !state.busy && state.error == null && state.turns.isNotEmpty,
    );
    bloc.add(const RetryAssistant());
    final state = await recovered;
    expect(state.turns.single.question, 'What is BLoC?');
    expect(state.turns.single.parts.single.sourceId, 'bloc');
  });

  test(
    'keeps every visible turn and sends all completed history that fits',
    () async {
      final repository = _ContextRepository();
      final bloc = AssistantBloc(repository);
      addTearDown(bloc.close);
      for (var i = 0; i < 22; i++) {
        final finished = bloc.stream.firstWhere((state) => !state.busy);
        bloc.add(AskAssistant('Question $i'));
        await finished;
      }
      expect(bloc.state.turns, hasLength(22));
      expect(repository.history.map((turn) => turn.question), [
        for (var i = 0; i < 21; i++) 'Question $i',
      ]);
      expect(repository.history.last.sourceIds, ['bloc']);
      expect(bloc.state.historyTrimmed, isFalse);
    },
  );

  test(
    'over-budget history keeps the recent turns and recalls named projects',
    () {
      final crypto = (
        question: 'How did he protect the upstream key? ${'語' * 300}',
        sourceIds: const ['crypto-research-app'],
      );
      final history = [
        crypto,
        for (var i = 0; i < 40; i++)
          (question: '$i ${'語' * 300}', sourceIds: ['offline-notes-app']),
      ];
      final selected = selectAssistantHistory(
        'Why did Crypto Research use a Worker?',
        history,
      );
      expect(selected.first, crypto);
      expect(
        selected.sublist(selected.length - 2),
        history.sublist(history.length - 2),
      );
      expect(selected.length, lessThan(history.length));
      expect(
        utf8
            .encode(jsonEncode(selected.map((turn) => turn.toJson()).toList()))
            .length,
        lessThanOrEqualTo(assistantHistoryBudgetBytes),
      );
      final matched = selectAssistantHistory(
        'How does Offline Notes sync?',
        history,
      );
      expect(matched, isNot(contains(crypto)));
    },
  );

  test('reset discards an in-flight answer', () async {
    final repository = _ContextRepository(pause: Completer<void>());
    final bloc = AssistantBloc(repository);
    addTearDown(bloc.close);
    final loading = bloc.stream.firstWhere((state) => state.busy);
    bloc.add(const AskAssistant('Tell me about BLoC'));
    await loading;
    final reset = bloc.stream.firstWhere((state) => state.turns.isEmpty);
    bloc.add(const ResetAssistant());
    await reset;
    repository.pause!.complete();
    await Future<void>.delayed(Duration.zero);
    expect(bloc.state.turns, isEmpty);
  });

  test('live failure can be replaced by a labeled offline answer', () async {
    final bloc = AssistantBloc(
      _OnceFailingRepository(),
      offlineRepository: const CuratedAssistantRepository(),
    );
    addTearDown(bloc.close);
    final failed = bloc.stream.firstWhere((state) => state.error != null);
    bloc.add(const AskAssistant('Which projects use BLoC?'));
    await failed;
    final finished = bloc.stream.firstWhere((state) => !state.busy);
    bloc.add(const RetryAssistant(offline: true));
    final state = await finished;
    expect(state.turns.single.offline, isTrue);
    expect(state.turns.single.parts.single.text, contains('\n\n'));
  });

  testWidgets('launcher teaser repeats until the visitor opens chat', (
    tester,
  ) async {
    initDependencies();
    addTearDown(() => dependencies.reset());
    await tester.pumpWidget(const PortfolioApp());
    await tester.pumpAndSettle();

    final teaser = find.text('Hi, I’m Saro!');
    expect(teaser, findsNothing);
    await tester.pump(const Duration(seconds: 1));
    expect(teaser, findsNothing);
    await tester.pump(const Duration(seconds: 1));
    expect(teaser, findsOneWidget);
    await tester.pump(const Duration(seconds: 9));
    expect(teaser, findsOneWidget);
    await tester.pump(const Duration(seconds: 1));
    expect(teaser, findsNothing);
    await tester.pump(const Duration(seconds: 50));
    expect(teaser, findsOneWidget);

    await tester.tap(find.byTooltip('Ask Saro'));
    await tester.pumpAndSettle();
    expect(teaser, findsNothing);
    await tester.pump(const Duration(minutes: 1));
    expect(teaser, findsNothing);

    await tester.tap(find.byTooltip('Close assistant'));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(minutes: 1));
    expect(teaser, findsNothing);

    dependencies<GoRouter>().go('/projects/crypto-research-app');
    await tester.pumpAndSettle();
    await tester.pump(const Duration(minutes: 1));
    expect(find.byTooltip('Ask Saro'), findsOneWidget);
    expect(teaser, findsNothing);
  });

  testWidgets('live answer shimmers, types, then becomes selectable', (
    tester,
  ) async {
    tester.binding.platformDispatcher.clearAccessibilityFeaturesTestValue();
    final pause = Completer<void>();
    final bloc = AssistantBloc(_ContextRepository(pause: pause));
    addTearDown(bloc.close);
    await tester.pumpWidget(
      BlocProvider.value(
        value: bloc,
        child: const MaterialApp(
          home: Scaffold(floatingActionButton: AssistantLauncher()),
        ),
      ),
    );
    await tester.tap(find.byTooltip('Ask Saro'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    bloc.add(const AskAssistant('What is BLoC?'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 30));
    final shimmer = find.descendant(
      of: find.byType(Dialog),
      matching: find.byType(ShaderMask),
    );
    expect(shimmer, findsOneWidget);

    pause.complete();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 30));
    expect(shimmer, findsNothing);
    expect(find.text('BLoC i'), findsOneWidget);
    expect(find.byTooltip('Copy answer'), findsNothing);

    await tester.pump(const Duration(milliseconds: 750));
    expect(
      find.byWidgetPredicate(
        (widget) =>
            widget is SelectableText &&
            widget.data == 'BLoC is used for state management.',
      ),
      findsOneWidget,
    );
    expect(find.byTooltip('Copy answer'), findsOneWidget);
  });

  for (final width in [390.0, 1440.0]) {
    testWidgets('curated assistant opens and answers at ${width.toInt()} px', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(Size(width, 850));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      initDependencies();
      addTearDown(() => dependencies.reset());
      await tester.pumpWidget(const PortfolioApp());
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Ask Saro'));
      await tester.pumpAndSettle();
      expect(find.byType(BackdropFilter), findsOneWidget);
      final surface = find
          .descendant(of: find.byType(Dialog), matching: find.byType(Material))
          .first;
      expect(
        tester.getSize(find.byType(ListView)).width,
        closeTo(tester.getSize(surface).width, 0.01),
      );
      expect(
        find.text('Offline mode · Saved portfolio answers'),
        findsOneWidget,
      );
      expect(find.text('Hi, I’m Saro.'), findsOneWidget);
      expect(
        tester
            .widget<IconButton>(
              find.byWidgetPredicate(
                (widget) =>
                    widget is IconButton && widget.tooltip == 'Send question',
              ),
            )
            .onPressed,
        isNull,
      );
      await tester.tap(find.text('How is the Crypto Research App built?'));
      await tester.pumpAndSettle();
      expect(
        find.widgetWithText(TextButton, 'Crypto Research App'),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
      await tester.tap(find.byTooltip('New conversation'));
      await tester.pumpAndSettle();
      final composer = find.descendant(
        of: find.byType(Dialog),
        matching: find.byType(TextField),
      );
      const multiline = 'First\nSecond\nThird\nFourth\nLast word';
      await tester.enterText(composer, multiline);
      await tester.pumpAndSettle();
      final field = tester.widget<TextField>(composer);
      final position = field.scrollController!.position;
      expect(position.maxScrollExtent, greaterThan(0));
      field.controller!.selection = const TextSelection.collapsed(offset: 0);
      position.jumpTo(position.minScrollExtent);
      await tester.pumpAndSettle();
      expect(position.extentBefore, closeTo(0, 0.01));
      field.controller!.selection = const TextSelection.collapsed(
        offset: multiline.length,
      );
      await tester.pumpAndSettle();
      expect(position.extentAfter, closeTo(0, 0.01));

      await tester.enterText(composer, 'How can I reach him?');
      await tester.pump();
      await tester.tap(find.byTooltip('Send question'));
      await tester.pumpAndSettle();
      expect(find.text('Offline answer'), findsOneWidget);
      expect(find.byTooltip('Copy answer'), findsOneWidget);
      final messenger = tester.binding.defaultBinaryMessenger;
      String? copied;
      messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
        if (call.method == 'Clipboard.setData') {
          copied = (call.arguments as Map)['text'] as String;
        }
        return null;
      });
      addTearDown(
        () => messenger.setMockMethodCallHandler(SystemChannels.platform, null),
      );
      await tester.tap(find.byTooltip('Copy answer'));
      await tester.pumpAndSettle();
      expect(copied, contains('portfolio contact form'));
      expect(copied, isNot(contains('allowance')));
      expect(
        find.descendant(
          of: find.byType(Dialog),
          matching: find.text('Answer copied'),
        ),
        findsOneWidget,
      );
      expect(find.byType(SnackBar), findsNothing);
      await tester.tap(find.byTooltip('Suggested questions'));
      await tester.pumpAndSettle();
      expect(find.text('How does Offline Notes synchronize?'), findsOneWidget);
      await tester.tap(find.text('How does Offline Notes synchronize?'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Close assistant'));
      await tester.pumpAndSettle();
      expect(find.byTooltip('Close assistant'), findsNothing);
      expect(find.byType(BackdropFilter), findsNothing);
    });
  }
}

class _ContextRepository implements AssistantRepository {
  _ContextRepository({this.pause});

  final Completer<void>? pause;
  List<AssistantContext> history = [];

  @override
  bool get isLive => true;

  @override
  Stream<AnswerPart> answer(
    String question,
    List<AssistantContext> history,
  ) async* {
    this.history = history;
    await pause?.future;
    yield (text: 'BLoC is used for state management.', sourceId: 'bloc');
  }
}

class _OnceFailingRepository implements AssistantRepository {
  int _calls = 0;

  @override
  bool get isLive => true;

  @override
  Stream<AnswerPart> answer(
    String question,
    List<AssistantContext> history,
  ) async* {
    if (_calls++ == 0) throw const AssistantFailure('Try again');
    yield (text: 'BLoC is used for state management.', sourceId: 'bloc');
  }
}
