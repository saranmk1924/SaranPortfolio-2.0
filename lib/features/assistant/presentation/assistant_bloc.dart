import 'package:flutter_bloc/flutter_bloc.dart';

import '../domain/assistant_repository.dart';

const assistantQuestionLimit = 500;

typedef ChatTurn = ({
  String question,
  List<AnswerPart> parts,
  bool offline,
  bool completed,
});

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
  const RetryAssistant({this.offline = false});
  final bool offline;
}

class ResetAssistant extends AssistantEvent {
  const ResetAssistant();
}

class AssistantBloc extends Bloc<AssistantEvent, AssistantState> {
  AssistantBloc(this._repository, {this.offlineRepository})
    : super(const AssistantState()) {
    on<AssistantEvent>(_respond);
  }

  final AssistantRepository _repository;
  final AssistantRepository? offlineRepository;
  int _conversation = 0;
  bool _hasOpenedChat = false;

  bool get isLive => _repository.isLive;
  bool get hasOpenedChat => _hasOpenedChat;

  void markChatOpened() => _hasOpenedChat = true;

  Future<void> _respond(
    AssistantEvent event,
    Emitter<AssistantState> emit,
  ) async {
    if (event is ResetAssistant) {
      _conversation++;
      emit(const AssistantState());
      return;
    }
    if (state.busy) return;
    final conversation = _conversation;
    final repository = event is RetryAssistant && event.offline
        ? offlineRepository ?? _repository
        : _repository;
    final previous = state.turns;
    final (question, retained) = switch (event) {
      AskAssistant(:final question) => (question.trim(), previous),
      RetryAssistant() when state.error != null && previous.isNotEmpty => (
        previous.last.question,
        previous.sublist(0, previous.length - 1),
      ),
      RetryAssistant() => ('', previous),
      ResetAssistant() => ('', previous),
    };
    if (question.isEmpty || question.length > assistantQuestionLimit) return;
    final bounded = retained.length > 19
        ? retained.sublist(retained.length - 19)
        : retained;
    final completed = bounded.where((turn) => turn.completed).toList();
    final history = completed
        .skip(completed.length > 4 ? completed.length - 4 : 0)
        .map(
          (turn) => (
            question: turn.question,
            sourceIds: turn.parts
                .map((part) => part.sourceId)
                .whereType<String>()
                .toSet()
                .take(5)
                .toList(),
          ),
        )
        .toList();
    final parts = <AnswerPart>[];
    void update({required bool busy, String? error}) {
      if (conversation != _conversation || emit.isDone) return;
      emit(
        AssistantState(
          turns: [
            ...bounded,
            (
              question: question,
              parts: error == null ? List.unmodifiable(parts) : const [],
              offline: !repository.isLive,
              completed: !busy && error == null,
            ),
          ],
          busy: busy,
          error: error,
        ),
      );
    }

    update(busy: true);
    try {
      await emit.onEach(
        repository.answer(question, history),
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
