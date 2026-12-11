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
      'Saran uses BLoC for state management in RevoRacers, P3 Reporting Tool, and AppStudio.',
      'Crypto Research App, Saran AI Assistant, and Offline Notes App also use BLoC.',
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
      'You can use the portfolio contact form when it is available. If it is unavailable or its monthly allowance is exhausted, the footer offers direct contact options.',
      'The footer lets visitors copy ${portfolioContact.email}${portfolioContact.phone == null ? '' : ' or ${portfolioContact.phone}'}. It also links to Saran’s GitHub${portfolioContact.linkedinUrl == null ? '' : ' and LinkedIn'} profiles.',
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
