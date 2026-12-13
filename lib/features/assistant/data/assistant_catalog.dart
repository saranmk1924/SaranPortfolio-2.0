import '../../../shared/content/portfolio_content.dart';

typedef Evidence = ({String id, String title, List<String> facts});

const suggestedQuestions = <String, List<String>>{
  'What projects has Saran worked on?': ['work', 'experience'],
  'How is the Crypto Research App built?': ['crypto-research-app'],
  'What is his experience with BLoC?': ['bloc'],
  'Which backend technologies has he used?': ['backend'],
  'What was Saran’s last drawn CTC?': ['last-ctc'],
  'What is Saran’s expected CTC?': ['expected-ctc'],
  'What is Saran’s notice period?': ['availability'],
  'How does Offline Notes synchronize?': ['offline-notes-app'],
  'What Flutter skills can Saran bring to a role?': ['skills', 'bloc'],
  'How can I contact Saran?': ['contact'],
};

const undocumentedAnswer =
    'That information is not documented in this portfolio. You can ask about projects, technologies, or contact options.';

String normalizeAssistantQuestion(String question) =>
    question.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), ' ').trim();

({List<String> records, List<String> choices}) matchAssistantQuestion(
  String question,
) {
  ({List<String> records, List<String> choices}) matched(List<String> ids) =>
      (records: ids, choices: const []);

  for (final entry in suggestedQuestions.entries) {
    if (question == normalizeAssistantQuestion(entry.key)) {
      return matched(entry.value);
    }
  }
  bool mentions(String phrase) => ' $question '.contains(' $phrase ');
  if ([
    'notice period',
    'join',
    'joiner',
    'joining',
    'availability',
    'available',
    'start immediately',
  ].any(mentions)) {
    return matched(const ['availability']);
  }
  if (['ctc', 'compensation'].any(mentions)) {
    return matched([
      if (!mentions('expected')) 'last-ctc',
      if (!mentions('last') && !mentions('previous') && !mentions('drawn'))
        'expected-ctc',
    ]);
  }
  if (mentions('expected salary')) return matched(const ['expected-ctc']);
  if (mentions('last drawn salary')) return matched(const ['last-ctc']);
  // Do not turn an undocumented qualification into a claim about that topic.
  if (['salary'].any(mentions)) {
    return matched(const []);
  }
  if (['degree', 'education', 'college', 'school', 'cgpa'].any(mentions)) {
    return matched(const ['education']);
  }
  if ([
    'certification',
    'certifications',
    'training',
    'saa c03',
    'solutions architect',
  ].any(mentions)) {
    return matched(const []);
  }
  final professionalMatches = [
    for (final project in professionalProjects)
      if (mentions(normalizeAssistantQuestion(project.name)))
        'professional-${normalizeAssistantQuestion(project.name).replaceAll(' ', '-')}',
  ];
  if (professionalMatches.isNotEmpty) return matched(professionalMatches);
  if (['virtusa', 'internship', 'intern', 'aws'].any(mentions)) {
    return matched(const ['career']);
  }
  if ([
    'revolution games',
    'employer',
    'employment',
    'companies',
    'career',
    'where does he work',
    'where did he work',
    'based',
    'location',
    'chennai',
  ].any(mentions)) {
    return matched(const ['career']);
  }
  final aliases = {
    for (final project in personalProjects)
      project.slug: _projectAliases(project.name),
  };
  final projects = [
    for (final project in personalProjects)
      if (aliases[project.slug]!.any(mentions)) project.slug,
  ];
  if (projects.isNotEmpty) return matched(projects);

  final words = question.split(' ');
  final closeProjects = [
    for (final project in personalProjects)
      if (aliases[project.slug]!.any((name) => _containsNearName(words, name)))
        project,
  ];
  if (closeProjects.length == 1) return matched([closeProjects.single.slug]);
  if (closeProjects.length > 1) {
    return (
      records: const [],
      choices: [for (final project in closeProjects) project.name],
    );
  }
  if (['contact', 'email', 'linkedin', 'reach him'].any(mentions)) {
    return matched(const ['contact']);
  }
  if (mentions('bloc')) return matched(const ['bloc']);
  if (['rest api', 'rest apis', 'backend'].any(mentions)) {
    return matched(const ['backend']);
  }
  final professional = mentions('professional') || mentions('work experience');
  final personal = mentions('personal');
  if (professional || personal) {
    return matched([
      if (professional) ...['experience', 'career'],
      if (personal) 'work',
    ]);
  }
  if (mentions('projects')) return matched(const ['work', 'experience']);
  if (['skills', 'technologies', 'flutter', 'dart'].any(mentions)) {
    return matched(const ['skills']);
  }
  return matched(const []);
}

Set<String> _projectAliases(String name) {
  final normalized = normalizeAssistantQuestion(name);
  return {normalized, normalized.replaceFirst(RegExp(r' app$'), '')};
}

bool _containsNearName(List<String> words, String alias) {
  final length = alias.split(' ').length;
  // Do not fuzzy-match short names or lone words inside unrelated questions.
  if (length < 2 || alias.length < 8) return false;
  for (var start = 0; start + length <= words.length; start++) {
    final phrase = words.sublist(start, start + length).join(' ');
    if (_oneTypoApart(phrase, alias)) return true;
  }
  return false;
}

bool _oneTypoApart(String a, String b) {
  if (a.length > b.length) return _oneTypoApart(b, a);
  if (b.length - a.length > 1 || a == b) return false;

  var first = 0;
  while (first < a.length && a.codeUnitAt(first) == b.codeUnitAt(first)) {
    first++;
  }
  if (a.length != b.length) {
    return a.substring(first) == b.substring(first + 1);
  }
  return a.substring(first + 1) == b.substring(first + 1) ||
      (first + 1 < a.length &&
          a.codeUnitAt(first) == b.codeUnitAt(first + 1) &&
          a.codeUnitAt(first + 1) == b.codeUnitAt(first) &&
          a.substring(first + 2) == b.substring(first + 2));
}

final assistantEvidence = <Evidence>[
  (
    id: 'career',
    title: 'Employment & internship',
    facts: [
      'Saran is based in Chennai.',
      for (final role in professionalRoles)
        '${role.company}: ${role.role}; ${role.dates}. ${role.contributions.join(' ')}',
    ],
  ),
  (id: 'education', title: 'Education', facts: educationFacts),
  (id: 'last-ctc', title: 'Last drawn CTC', facts: [lastDrawnCtc]),
  (id: 'expected-ctc', title: 'Expected CTC', facts: [expectedCtc]),
  (
    id: 'availability',
    title: 'Joining availability',
    facts: [joiningAvailability],
  ),
  for (final project in professionalProjects)
    (
      id: 'professional-${normalizeAssistantQuestion(project.name).replaceAll(' ', '-')}',
      title: project.name,
      facts: [
        '${project.name} uses ${project.stack}. ${project.description}',
        ...professionalProjectDetails[project.name] ?? const <String>[],
      ],
    ),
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
      'The portfolio lists Firebase, REST APIs, the Gemini API, and Cloudflare.',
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
