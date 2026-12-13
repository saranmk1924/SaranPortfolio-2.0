typedef AnswerPart = ({String text, String? sourceId});
typedef AssistantContext = ({String question, List<String> sourceIds});

extension AssistantContextJson on AssistantContext {
  Map<String, Object> toJson() => {
    'question': question,
    'sourceIds': sourceIds,
  };
}

abstract interface class AssistantRepository {
  bool get isLive;

  Stream<AnswerPart> answer(String question, List<AssistantContext> history);
}

class AssistantFailure implements Exception {
  const AssistantFailure(this.message);

  final String message;
}
