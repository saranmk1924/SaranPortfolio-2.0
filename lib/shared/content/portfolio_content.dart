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
  'Based in Chennai, I focus on responsive UI/UX implementation, modular architecture, performance optimization, testing, debugging, and cross-functional collaboration.',
  'I work across Flutter interfaces, state management, REST APIs, and local persistence. My professional projects span tournament management, reporting and template tools, employee workflows, and app-building tools.',
  'My personal projects explore how those pieces fit together: a mobile market research app, a streaming AI assistant, and an offline-first notes app that reconciles local and server changes.',
];

typedef ProfessionalRole = ({
  String company,
  String role,
  String dates,
  List<String> contributions,
});

const professionalRoles = <ProfessionalRole>[
  (
    company: 'Revolution Games Private Limited',
    role: 'Junior Software Engineer (Flutter Developer)',
    dates: 'September 2024 – February 2026',
    contributions: [
      'Built responsive cross-platform interfaces with Flutter and Dart, integrated RESTful APIs, and used BLoC for maintainable state management.',
      'Worked with Firebase hosting and web deployment, performance optimization, testing, debugging, and cross-functional teams.',
    ],
  ),
  (
    company: 'Virtusa',
    role: 'AWS Cloud Intern',
    dates: 'January 2023 – April 2023',
    contributions: [
      'Gained introductory exposure to cloud computing during the internship.',
    ],
  ),
];

const educationFacts = [
  'Bachelor of Engineering in Computer Science and Engineering, RMK College of Engineering and Technology, Chennai; August 2019 – April 2023; CGPA 8.61.',
  'Class 12, Velammal Matriculation Higher Secondary School, Chennai; March 2018 – March 2019; 79.83%.',
  'Class 10, Sri Ram Dayal Khemka Vivekananda Vidyalaya Junior College, Chennai; March 2016 – March 2017; CGPA 9.2.',
];

const lastDrawnCtc = 'Saran’s last drawn CTC was ₹3 lakh per annum (3 LPA).';
const expectedCtc = 'Saran’s expected CTC is ₹5 lakh per annum (5 LPA).';
const joiningAvailability =
    'Saran is an immediate joiner and is available to start immediately.';

// Additive resume details. Existing project descriptions and personal projects stay intact.
const professionalProjectDetails = <String, List<String>>{
  'RevoRacers': [
    'A competitive car-racing tournament platform with separate Organizer (Admin Panel) and Player (Public App) applications.',
    'Organizer contributions: tournament creation and management, fixture generation and scheduling, a registration dashboard to approve or reject players and teams, and structured admin workflows using BLoC.',
    'Player contributions: joining teams, team-owner approval or rejection of player invites, accepting team invitations, and getting or updating player profiles.',
    'Built dynamic language switching, leaderboard/points/statistics displays, upcoming and completed fixtures, and a Gmail-style team messaging interface.',
    'Integrated the Flutter application with a Unity-based game engine for real-time tournament connectivity.',
  ],
  'P3 Reporting Tool': [
    'A dynamic reporting and template tool comparable to Word and Excel document workflows.',
    'Mapped text, images, links, dates, and tables from a right-side property panel into the main document area.',
    'Implemented addition, subtraction, multiplication, and division across table rows and columns with real-time updates; used BLoC for state management.',
  ],
  'RG Workspace': [
    'Built leave applications and status views, with admin or lead approval, rejection, editing, and deletion of leave requests.',
    'Implemented responsive Flutter forms with validation and user feedback, and REST APIs for leave submission, retrieval, and status updates.',
  ],
  'Endraw': [
    'Implemented Login, Forgot Password, and Sign Up interfaces integrated with backend APIs.',
    'Built admin template and category modules with add, edit, delete, and fetch operations, maintaining consistent interfaces across screens.',
  ],
  'AppStudio': [
    'Contributed to My Projects with add, edit, delete, and project listing features.',
    'Worked on Express Builder onboarding: project type selection, template listing, and page selection.',
    'Used BLoC for complex UI states and asynchronous operations. The resume described the project as in development at that time; its current delivery status is not documented.',
  ],
};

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
  'Cloud & tooling': ['Cloudflare', 'Git'],
  'Languages & web': ['Dart', 'Java', 'HTML', 'CSS'],
};
