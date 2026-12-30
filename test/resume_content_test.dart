import 'package:flutter_test/flutter_test.dart';
import 'package:saran_portfolio/features/assistant/data/assistant_catalog.dart';
import 'package:saran_portfolio/features/assistant/data/assistant_repositories.dart';

void main() {
  test('professional projects have individual offline evidence', () async {
    const repository = CuratedAssistantRepository();
    for (final (question, source, detail) in [
      ('Explain RevoRacers', 'professional-revoracers', 'Unity'),
      ('Explain P3 Reporting Tool', 'professional-p3-reporting-tool', 'dates'),
      ('Explain RG Workspace', 'professional-rg-workspace', 'leave'),
      ('Explain Endraw', 'professional-endraw', 'Forgot Password'),
      ('Explain AppStudio', 'professional-appstudio', 'page selection'),
    ]) {
      final answer = await repository.answer(question, []).single;
      expect(answer.sourceId, source);
      expect(answer.text, contains(detail));
    }
  });

  test('employment and education use approved facts', () async {
    const repository = CuratedAssistantRepository();
    for (final (question, source, detail) in [
      ('Where did he work?', 'career', 'September 2024'),
      ('What did he do at Virtusa?', 'career', 'AWS Cloud Intern'),
      ('What is his education?', 'education', '8.61'),
    ]) {
      final answer = await repository.answer(question, []).single;
      expect(answer.sourceId, source);
      expect(answer.text, contains(detail));
    }
    final ids = assistantEvidence.map((record) => record.id).toList();
    expect(ids.toSet().length, ids.length);
    final awsRecords = assistantEvidence.where(
      (record) => record.facts.any((fact) => fact.contains('AWS')),
    );
    expect(awsRecords.map((record) => record.id), ['career']);
    expect(
      assistantEvidence.expand((record) => record.facts).join(' '),
      isNot(contains('CloudFormation')),
    );
    expect(ids, isNot(contains('training')));
  });

  test('private recruitment questions have no offline answer', () async {
    const repository = CuratedAssistantRepository();
    for (final question in [
      'What was his last drawn CTC?',
      'What is his expected CTC?',
      'What is his notice period?',
    ]) {
      final answer = await repository.answer(question, []).single;
      expect(answer.sourceId, isNull);
    }
  });
}
