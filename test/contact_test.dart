import 'dart:async';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:saran_portfolio/features/contact/data/worker_contact_repository.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:saran_portfolio/features/contact/domain/contact_repository.dart';
import 'package:saran_portfolio/features/contact/presentation/contact_bloc.dart';
import 'package:saran_portfolio/features/contact/presentation/contact_form.dart';

const message = (
  name: 'Test Visitor',
  email: 'visitor@example.test',
  subject: 'About the portfolio',
  message: 'This is a local test.',
);

void main() {
  test('offline submission fails before verification or delivery', () async {
    final repository = WorkerContactRepository(
      Uri.parse('https://worker.example.test/contact'),
      isOnline: () => false,
      createClient: () => throw StateError('Must not attempt delivery'),
    );
    await expectLater(
      repository.send(message, 'offline-test'),
      throwsA(
        isA<ContactFailure>().having(
          (failure) => failure.message,
          'message',
          contains('No internet connection'),
        ),
      ),
    );
  });

  test('accepted submission completes successfully', () async {
    final repository = WorkerContactRepository(
      Uri.parse('https://worker.example.test/contact'),
      createClient: () =>
          MockClient((_) async => http.Response('{"ok":true}', 202)),
    );
    await repository.send(message, '123');
  });

  test(
    'retains Formspree and Worker limit results in the data layer',
    () async {
      final endpoint = Uri.parse('https://worker.example.test/contact');
      final atProviderLimit = WorkerContactRepository(
        endpoint,
        createClient: () => MockClient(
          (_) async => http.Response('{"code":"email_capacity"}', 503),
        ),
      );
      await expectLater(
        atProviderLimit.send(message, '123'),
        throwsA(isA<ContactFailure>()),
      );

      final blockedByWorker = WorkerContactRepository(
        endpoint,
        createClient: () => MockClient((_) async => http.Response('{}', 429)),
      );
      await expectLater(
        blockedByWorker.send(message, '123'),
        throwsA(isA<ContactFailure>()),
      );
    },
  );

  test('unconfirmed provider delivery warns about duplicate retries', () async {
    final repository = WorkerContactRepository(
      Uri.parse('https://worker.example.test/contact'),
      createClient: () => MockClient(
        (_) async => http.Response('{"code":"email_delivery_unknown"}', 503),
      ),
    );
    await expectLater(
      repository.send(message, '123'),
      throwsA(
        isA<ContactFailure>().having(
          (failure) => failure.message,
          'message',
          contains('duplicate'),
        ),
      ),
    );
  });
  test('shows the safe test-recipient diagnostic from the Worker', () async {
    final repository = WorkerContactRepository(
      Uri.parse('https://worker.example.test/contact'),
      createClient: () => MockClient(
        (_) async => http.Response('{"code":"email_test_recipient"}', 503),
      ),
    );
    await expectLater(
      repository.send(message, '123'),
      throwsA(
        isA<ContactFailure>().having(
          (failure) => failure.message,
          'message',
          contains('Resend account'),
        ),
      ),
    );
  });

  test('retry reuses the key and ignores concurrent submissions', () async {
    final repository = _ControlledRepository();
    final bloc = ContactBloc(repository);
    addTearDown(bloc.close);
    final sending = bloc.stream.firstWhere(
      (state) => state.status == ContactStatus.sending,
    );
    bloc.add(const SendContact(message));
    await sending;
    bloc.add(const SendContact(message));
    await Future<void>.delayed(Duration.zero);
    expect(repository.keys, hasLength(1));

    final failed = bloc.stream.firstWhere(
      (state) => state.status == ContactStatus.failed,
    );
    repository.result.completeError(const ContactFailure('Retry later'));
    await failed;

    repository.result = Completer<void>();
    final retry = bloc.stream.firstWhere(
      (state) => state.status == ContactStatus.sending,
    );
    bloc.add(const SendContact(message));
    await retry;
    expect(repository.keys, hasLength(2));
    expect(repository.keys[1], repository.keys[0]);
    final accepted = bloc.stream.firstWhere(
      (state) => state.status == ContactStatus.accepted,
    );
    repository.result.complete();
    await accepted;
  });

  testWidgets(
    'validates inputs and clears them only after provider acceptance',
    (tester) async {
      final repository = _ControlledRepository();
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: BlocProvider(
                create: (_) => ContactBloc(repository),
                child: const ContactForm(),
              ),
            ),
          ),
        ),
      );
      final submit = find.text('Send message');
      await tester.ensureVisible(submit);
      await tester.tap(submit);
      await tester.pump();
      expect(find.text('Required'), findsNWidgets(4));
      expect(repository.keys, isEmpty);

      final inputs = find.byType(TextFormField);
      for (final label in ['Name', 'Email', 'Subject', 'Message']) {
        expect(find.text('$label *'), findsOneWidget);
      }
      await tester.enterText(inputs.at(1), 'invalid');
      await tester.pump();
      expect(find.text('Enter a valid email address.'), findsOneWidget);
      for (final (index, value) in [
        message.name,
        message.email,
        message.subject,
        message.message,
      ].indexed) {
        await tester.enterText(inputs.at(index), value);
      }
      await tester.pump();
      expect(find.text('Required'), findsNothing);
      expect(find.text('Enter a valid email address.'), findsNothing);
      await tester.ensureVisible(submit);
      await tester.tap(submit);
      await tester.pump();
      expect(find.text('Sending your message…'), findsOneWidget);
      expect(find.text('Your message was submitted.'), findsNothing);
      repository.result.completeError(
        const ContactFailure('Connection failed'),
      );
      await tester.pumpAndSettle();
      expect(find.text('Your message was submitted.'), findsNothing);
      expect(find.text('Connection failed'), findsOneWidget);
      expect(find.text(message.message), findsOneWidget);

      repository.result = Completer<void>();
      await tester.ensureVisible(submit);
      await tester.tap(submit);
      await tester.pump();
      repository.result.complete();
      await tester.pumpAndSettle();
      expect(find.text('Your message was submitted.'), findsOneWidget);
      expect(find.text(message.message), findsNothing);
      for (final field in tester.widgetList<TextFormField>(inputs)) {
        expect(field.controller!.text, isEmpty);
      }
    },
  );
}

class _ControlledRepository implements ContactRepository {
  final keys = <String>[];
  Completer<void> result = Completer();

  @override
  bool get isConfigured => true;

  @override
  Future<void> send(ContactMessage message, String key) {
    keys.add(key);
    return result.future;
  }
}
