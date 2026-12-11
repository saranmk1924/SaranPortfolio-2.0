import 'package:flutter_bloc/flutter_bloc.dart';

import '../domain/assistant_repository.dart';

const assistantQuestionLimit = 500;

typedef ChatTurn = ({String question, List<AnswerPart> parts});

class AssistantState {
  const AssistantState({this.turns = const [], this.busy = false, this.error});

  final List<ChatTurn> turns;
  final bool busy;
  final String? error;
}

sealed class AssistantEvent {
  const AssistantEvent();
}

class AskAssistant extends AssistantEvent {
  const AskAssistant(this.question);
  final String question;
}

class RetryAssistant extends AssistantEvent {
  const RetryAssistant();
}

class AssistantBloc extends Bloc<AssistantEvent, AssistantState> {
  AssistantBloc(this._repository) : super(const AssistantState()) {
    on<AssistantEvent>(_respond);
  }

  final AssistantRepository _repository;
  bool get isLive => _repository.isLive;

  Future<void> _respond(
    AssistantEvent event,
    Emitter<AssistantState> emit,
  ) async {
    if (state.busy) return;
    final previous = state.turns;
    final (question, retained) = switch (event) {
      AskAssistant(:final question) => (question.trim(), previous),
      RetryAssistant() when state.error != null && previous.isNotEmpty => (
        previous.last.question,
        previous.sublist(0, previous.length - 1),
      ),
      RetryAssistant() => ('', previous),
    };
    if (question.isEmpty || question.length > assistantQuestionLimit) return;
    final bounded = retained.length > 19
        ? retained.sublist(retained.length - 19)
        : retained;
    final historyStart = bounded.length > 4 ? bounded.length - 4 : 0;
    final history = bounded
        .skip(historyStart)
        .map((turn) => turn.question)
        .toList();
    final parts = <AnswerPart>[];
    void update({required bool busy, String? error}) {
      emit(
        AssistantState(
          turns: [
            ...bounded,
            (question: question, parts: List.unmodifiable(parts)),
          ],
          busy: busy,
          error: error,
        ),
      );
    }

    update(busy: true);
    try {
      await emit.onEach(
        _repository.answer(question, history),
        onData: (part) {
          parts.add(part);
          update(busy: true);
        },
      );
      if (!emit.isDone) update(busy: false);
    } on AssistantFailure catch (error) {
      if (!emit.isDone) update(busy: false, error: error.message);
    } on Exception {
      if (!emit.isDone) {
        update(busy: false, error: 'Something went wrong. Please retry.');
      }
    }
  }
}
