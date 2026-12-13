import '../../../shared/content/portfolio_content.dart';

typedef Evidence = ({String id, String title, List<String> facts});

const suggestedQuestions = <String, List<String>>{
  'What projects has Saran worked on?': ['work', 'experience'],
  'How is the Crypto Research App built?': ['crypto-research-app'],
  'What is his experience with BLoC?': ['bloc'],
  'Which backend technologies has he used?': ['backend'],
  'How does Offline Notes synchronize?': ['offline-notes-app'],
  'What Flutter skills can Saran bring to a role?': ['skills', 'bloc'],
  'How can I contact Saran?': ['contact'],
};

const undocumentedAnswer =
    'That information is not documented in this portfolio. You can ask about projects, technologies, or contact options.';

String normalizeAssistantQuestion(String question) =>
    question.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), ' ').trim();

List<String> matchAssistantQuestion(String question) {
  for (final entry in suggestedQuestions.entries) {
    if (question == normalizeAssistantQuestion(entry.key)) return entry.value;
  }
  bool mentions(String phrase) => ' $question '.contains(' $phrase ');
  // Do not turn an undocumented qualification into a claim about that topic.
  if ([
    'certification',
    'certifications',
    'salary',
    'degree',
    'education',
  ].any(mentions)) {
    return const [];
  }
  final projects = [
    for (final project in personalProjects)
      if (mentions(normalizeAssistantQuestion(project.name)) ||
          mentions(
            normalizeAssistantQuestion(project.name)
                .replaceFirst(RegExp(r' app$'), ''),
          ))
        project.slug,
  ];
  if (projects.isNotEmpty) return projects;
  if (['contact', 'email', 'linkedin', 'reach him'].any(mentions)) {
    return const ['contact'];
  }
  if (mentions('bloc')) return const ['bloc'];
  if (['rest api', 'rest apis', 'backend', 'aws'].any(mentions)) {
    return const ['backend'];
  }
  final professional = mentions('professional') || mentions('work experience');
  final personal = mentions('personal');
  if (professional || personal) {
    return [if (professional) 'experience', if (personal) 'work'];
  }
  if (mentions('projects')) return const ['work', 'experience'];
  if (['skills', 'technologies', 'flutter', 'dart'].any(mentions)) {
    return const ['skills'];
  }
  return const [];
}

final assistantEvidence = <Evidence>[
  (
    id: 'work',
    title: 'Personal projects',
    facts: [
      'Saran’s personal projects include ${personalProjects.map((project) => project.name).join(', ')}.',
    ],
  ),
  (
    id: 'experience',
    title: 'Professional experience',
    facts: [
      'Professional projects include ${professionalProjects.map((project) => project.name).join(', ')}.',
      for (final project in professionalProjects)
        '${project.name} uses ${project.stack}. ${project.description}',
    ],
  ),
  (
    id: 'bloc',
    title: 'BLoC experience',
    facts: [
      'Professional projects using BLoC: ${professionalProjects.where((project) => project.stack.contains('BLoC')).map((project) => project.name).join(', ')}.',
      'Personal projects using BLoC: ${personalProjects.where((project) => project.stack.contains('BLoC')).map((project) => project.name).join(', ')}.',
    ],
  ),
  (
    id: 'backend',
    title: 'Backend and APIs',
    facts: [
      'The portfolio lists Firebase, REST APIs, the Gemini API, Cloudflare, and AWS.',
      'Crypto Research App and Saran AI Assistant use a Cloudflare Workers proxy. Offline Notes App uses a MockAPI.io REST API.',
    ],
  ),
  (
    id: 'skills',
    title: 'Technical skills',
    facts: [
      'Saran’s portfolio documents Flutter and Dart work across professional and personal projects.',
      for (final group in skillGroups.entries)
        '${group.key}: ${group.value.join(', ')}.',
    ],
  ),
  (
    id: 'contact',
    title: 'Contact',
    facts: [
      'You can send Saran a message using the portfolio contact form or use the contact options below.',
      'You can copy Saran’s email address (${portfolioContact.email})${portfolioContact.phone == null ? '' : ' or phone number (${portfolioContact.phone})'}. You can also visit his GitHub${portfolioContact.linkedinUrl == null ? '' : ' or LinkedIn'} profile${portfolioContact.linkedinUrl == null ? '' : 's'}.',
    ],
  ),
  for (final project in personalProjects)
    (
      id: project.slug,
      title: project.name,
      facts: [
        project.summary,
        'The stack includes ${project.stack.join(', ')}.',
        ...project.features,
        ...project.decisions,
        if (project.planned.isNotEmpty)
          'Planned, not implemented: ${project.planned.join(' ')}',
      ],
    ),
];

Map<String, Object> exportAssistantCatalog() => {
  'evidence': [
    for (final record in assistantEvidence)
      {'id': record.id, 'title': record.title, 'facts': record.facts},
  ],
  'suggestions': suggestedQuestions,
  'undocumented': undocumentedAnswer,
};
