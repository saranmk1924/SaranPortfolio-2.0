import 'dart:convert';

import '../../../shared/content/portfolio_content.dart';
import 'assistant_repository.dart';

// A deterministic byte budget for history, not a Gemini tokenizer. Leave
// room in the Worker's 16 KiB payload limit for the new question and envelope.
const assistantHistoryBudgetBytes = 8 * 1024;

List<AssistantContext> selectAssistantHistory(
  String question,
  List<AssistantContext> history,
) {
  final encodedLengths = [
    for (final turn in history) utf8.encode(jsonEncode(turn.toJson())).length,
  ];
  final fullSize =
      encodedLengths.fold(2, (size, bytes) => size + bytes + 1) -
      (history.isEmpty ? 0 : 1);
  if (fullSize <= assistantHistoryBudgetBytes) return history;

  final query = ' ${_normalize(question)} ';
  final namedProjects = {
    for (final project in personalProjects)
      if (query.contains(
        ' ${_normalize(project.name).replaceFirst(RegExp(r' app$'), '')} ',
      ))
        project.slug,
  };
  final recentFirst = [for (var i = history.length - 1; i >= 0; i--) i];
  bool citesNamedProject(int index) =>
      history[index].sourceIds.any(namedProjects.contains);

  final priority = <int>{
    ...recentFirst.take(2),
    ...recentFirst.where(
      (index) =>
          history[index].sourceIds.length == 1 && citesNamedProject(index),
    ),
    ...recentFirst.where(citesNamedProject),
    ...recentFirst,
  };
  final selected = <int>[];
  var bytes = 2; // JSON array brackets.
  for (final index in priority) {
    final cost = encodedLengths[index] + (selected.isEmpty ? 0 : 1);
    if (bytes + cost > assistantHistoryBudgetBytes) continue;
    selected.add(index);
    bytes += cost;
  }
  selected.sort();
  return [for (final index in selected) history[index]];
}

String _normalize(String value) =>
    value.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), ' ').trim();
