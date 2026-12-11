typedef AnswerPart = ({String text, String? sourceId});

abstract interface class AssistantRepository {
  bool get isLive;

  Stream<AnswerPart> answer(String question, List<String> history);
}

class AssistantFailure implements Exception {
  const AssistantFailure(this.message);

  final String message;
}
