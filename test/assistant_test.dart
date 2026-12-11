import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:saran_portfolio/core/di/dependencies.dart';
import 'package:saran_portfolio/features/assistant/data/assistant_repositories.dart';
import 'package:saran_portfolio/features/assistant/domain/assistant_repository.dart';
import 'package:saran_portfolio/features/assistant/presentation/assistant_bloc.dart';
import 'package:saran_portfolio/portfolio_app.dart';

void main() {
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

      await tester.tap(find.byTooltip('Ask my portfolio'));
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
        find.text('Curated answers only. Live AI is not configured.'),
        findsOneWidget,
      );
      await tester.tap(find.text('How is the Crypto Research App built?'));
      await tester.pumpAndSettle();
      expect(
        find.widgetWithText(TextButton, 'Crypto Research App'),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
      await tester.tap(find.byTooltip('Close assistant'));
      await tester.pumpAndSettle();
      expect(find.byTooltip('Close assistant'), findsNothing);
      expect(find.byType(BackdropFilter), findsNothing);
    });
  }
}

class _OnceFailingRepository implements AssistantRepository {
  int _calls = 0;

  @override
  bool get isLive => true;

  @override
  Stream<AnswerPart> answer(String question, List<String> history) async* {
    if (_calls++ == 0) throw const AssistantFailure('Try again');
    yield (text: 'BLoC is used for state management.', sourceId: 'bloc');
  }
}
