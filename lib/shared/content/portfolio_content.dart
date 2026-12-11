typedef PortfolioIdentity = ({String name, String role, String githubUrl});

const PortfolioIdentity portfolioIdentity = (
  name: 'Saran M K',
  role: 'Flutter Developer',
  githubUrl: 'https://github.com/saranmk1924',
);

typedef PortfolioContact = ({String email, String? phone, String? linkedinUrl});

const PortfolioContact portfolioContact = (
  email: 'mksaran0@gmail.com',
  phone: '9840795810',
  linkedinUrl: 'https://www.linkedin.com/in/saran-m-k-163069228/',
);

const portfolioIntroduction =
    'I build Flutter applications in Dart, with a focus on BLoC, REST API integration, and architecture for complex workflows.';

const portfolioAbout = [
  'I work across Flutter interfaces, state management, REST APIs, and local persistence. My professional projects span tournament management, reporting and template tools, employee workflows, and app-building tools.',
  'My personal projects explore how those pieces fit together: a mobile market research app, a streaming AI assistant, and an offline-first notes app that reconciles local and server changes.',
];

typedef ProfessionalProject = ({String name, String stack, String description});

const professionalProjects = <ProfessionalProject>[
  (
    name: 'RevoRacers',
    stack: 'Flutter · BLoC',
    description: 'Tournament creation, fixture generation and scheduling, organizer and player workflows, team management, leaderboards, statistics, and localization.',
  ),
  (
    name: 'P3 Reporting Tool',
    stack: 'Flutter · BLoC',
    description: 'A structured document and template editor with text, images, links, tables, and real-time arithmetic calculations.',
  ),
  (
    name: 'RG Workspace',
    stack: 'Flutter · setState · REST APIs',
    description: 'Employee leave and permission workflows, task CRUD, and admin approvals and rejections.',
  ),
  (
    name: 'Endraw',
    stack: 'Flutter',
    description: 'A Canva-inspired design platform with authentication and admin tools for managing templates and categories.',
  ),
  (
    name: 'AppStudio',
    stack: 'Flutter · BLoC · Drift',
    description: 'Project and template creation, an Express Builder workflow, and offline persistence for complex UI state.',
  ),
];

typedef PersonalProject = ({
  String slug,
  String name,
  String summary,
  String category,
  List<String> stack,
  List<String> features,
  List<String> decisions,
  List<String> planned,
  String githubUrl,
});

const personalProjects = <PersonalProject>[
  (
    slug: 'crypto-research-app',
    name: 'Crypto Research App',
    summary: 'Research live crypto markets, compare historical performance, and keep a local watchlist.',
    category: 'Market research',
    stack: [
      'Flutter',
      'Dart',
      'BLoC',
      'Clean Architecture',
      'CoinGecko',
      'Workers',
      'Hive',
      'GetIt',
    ],
    features: [
      'Live market data with search, sorting, filters, and pagination.',
      'Coin detail views with charts, market statistics, and supply information.',
      'Trending coins and local Hive watchlists.',
    ],
    decisions: [
      'A Cloudflare Workers proxy protects upstream API credentials and caches responses.',
      'BLoC and Clean Architecture separate presentation from data access; GetIt wires dependencies.',
    ],
    planned: [],
    githubUrl: 'https://github.com/saranmk1924/crypto-research-app',
  ),
  (
    slug: 'saran-ai-assistant',
    name: 'Saran AI Assistant',
    summary: 'An in-progress Gemini chat app with live streaming responses and saved on-device conversation history.',
    category: 'In progress',
    stack: ['Flutter', 'Dart', 'BLoC', 'Gemini API', 'SSE', 'Workers'],
    features: [
      'Streaming chat over SSE with conversation context and local history.',
    ],
    decisions: [
      'A Cloudflare Workers proxy keeps provider requests behind a backend boundary.',
    ],
    planned: [
      'Summarization and content generation.',
      'Document Q&A using retrieval-augmented generation (RAG), including chunking, embeddings, and vector search.',
      'MCP server integration.',
      'Vector database integration.',
    ],
    githubUrl: 'https://github.com/saranmk1924/Saran-AI-Chat-Assistant',
  ),
  (
    slug: 'offline-notes-app',
    name: 'Offline Notes App',
    summary: 'Create and edit notes offline, then reconcile changes with the server when connectivity returns.',
    category: 'Offline-first',
    stack: ['Flutter', 'BLoC', 'Hive', 'REST APIs', 'Clean Architecture'],
    features: [
      'Offline-first create, read, update, and delete operations.',
      'Automatic and manual bidirectional synchronization.',
    ],
    decisions: [
      'Hive stores notes locally; a MockAPI.io REST API handles the remote side of synchronization.',
      'Conflict resolution handles simultaneous changes on the device and server.',
    ],
    planned: [],
    githubUrl: 'https://github.com/saranmk1924/OfflineNotesApp',
  ),
];

const skillGroups = <String, List<String>>{
  'Cross-platform': ['Flutter'],
  'State & storage': ['BLoC', 'Hive'],
  'Backend & APIs': ['Firebase', 'REST APIs', 'Gemini API'],
  'Cloud & tooling': ['Cloudflare', 'AWS', 'Git'],
  'Languages & web': ['Dart', 'Java', 'HTML', 'CSS'],
};
