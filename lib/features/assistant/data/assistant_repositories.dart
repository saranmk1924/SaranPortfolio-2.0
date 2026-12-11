import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../domain/assistant_repository.dart';
import 'assistant_catalog.dart';

class CuratedAssistantRepository implements AssistantRepository {
  const CuratedAssistantRepository();

  @override
  bool get isLive => false;

  @override
  Stream<AnswerPart> answer(String question, List<String> history) async* {
    final records = suggestedQuestions[question];
    if (records == null) {
      yield (text: undocumentedAnswer, sourceId: null);
      return;
    }
    for (final id in records) {
      final evidence = assistantEvidence.firstWhere(
        (record) => record.id == id,
      );
      yield (text: evidence.facts.join(' '), sourceId: id);
    }
  }
}

class WorkerAssistantRepository implements AssistantRepository {
  const WorkerAssistantRepository(
    this.endpoint, {
    this.createClient = http.Client.new,
  });

  final Uri endpoint;
  final http.Client Function() createClient;
  static const _timeout = Duration(seconds: 25);

  @override
  bool get isLive => true;

  @override
  Stream<AnswerPart> answer(String question, List<String> history) async* {
    final client = createClient();
    try {
      final request = http.Request('POST', endpoint)
        ..headers['content-type'] = 'application/json'
        ..headers['accept'] = 'text/event-stream'
        ..body = jsonEncode({'question': question, 'history': history});
      final response = await client.send(request).timeout(_timeout);
      if (response.statusCode == 429) {
        throw const AssistantFailure('Too many requests. Try again shortly.');
      }
      if (response.statusCode != 200 ||
          !(response.headers['content-type'] ?? '').startsWith(
            'text/event-stream',
          )) {
        throw const AssistantFailure(
          'The assistant is unavailable. Please try again.',
        );
      }

      var received = false;
      var completed = false;
      var bytes = 0;
      await for (final line
          in response.stream
              .map((chunk) {
                bytes += chunk.length;
                if (bytes > 32768) {
                  throw const FormatException('Oversized response');
                }
                return chunk;
              })
              .transform(utf8.decoder)
              .transform(const LineSplitter())
              .timeout(_timeout)) {
        if (line == 'data: [DONE]') {
          completed = true;
          continue;
        }
        if (completed && line.startsWith('data: ')) {
          throw const FormatException('Unexpected data after completion');
        }
        if (!line.startsWith('data: ')) continue;
        final value = jsonDecode(line.substring(6));
        if (value is! Map<String, dynamic>) {
          throw const FormatException('Invalid answer');
        }
        final text = value['text'];
        final id = value['sourceId'];
        if (text is! String ||
            text.trim().isEmpty ||
            (id != null &&
                !assistantEvidence.any((record) => record.id == id))) {
          throw const FormatException('Invalid answer part');
        }
        received = true;
        yield (text: text, sourceId: id as String?);
      }
      if (completed && received) return;
      throw const AssistantFailure(
        'The response was interrupted. Please retry.',
      );
    } on TimeoutException {
      throw const AssistantFailure(
        'The assistant took too long to answer. Please retry.',
      );
    } on http.ClientException {
      throw const AssistantFailure(
        'Could not connect. Check your connection and retry.',
      );
    } on FormatException {
      throw const AssistantFailure(
        'The assistant returned an incomplete response. Please retry.',
      );
    } finally {
      client.close();
    }
  }
}
