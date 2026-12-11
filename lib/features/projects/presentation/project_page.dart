import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/widgets/hover_lift.dart';
import '../../../core/widgets/portfolio_layout.dart';
import '../../../core/widgets/viewport_reveals.dart';
import '../../../shared/content/portfolio_content.dart';
import '../../../shared/widgets/external_link.dart';
import '../../../shared/widgets/section_frame.dart';
import '../../assistant/presentation/assistant_dialog.dart';

class ProjectPage extends StatelessWidget {
  const ProjectPage({super.key, required this.project});
  final PersonalProject project;

  Widget _relatedProjects(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text(
        'Explore other projects',
        style: Theme.of(context).textTheme.titleMedium,
      ),
      const SizedBox(height: 12),
      for (final other in personalProjects.where((p) => p.slug != project.slug))
        TextButton.icon(
          onPressed: () =>
              context.goNamed('project', pathParameters: {'slug': other.slug}),
          icon: const Icon(Icons.arrow_outward, size: 16),
          label: Text(other.name),
          style: TextButton.styleFrom(
            alignment: Alignment.centerLeft,
            minimumSize: const Size(48, 48),
          ),
        ),
    ],
  );

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final wide = MediaQuery.sizeOf(context).width >= 1100;
    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 20),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            onPressed: () =>
                context.canPop() ? context.pop() : context.goNamed('home'),
            icon: const Icon(Icons.arrow_back),
            label: const Text('Back to portfolio'),
          ),
        ),
        const SizedBox(height: 18),
        RevealOnEntry(child: _ProjectIntroduction(project: project)),
        const SizedBox(height: 20),
        _Details(title: 'Implemented functionality', items: project.features),
        _Details(
          title: 'Architecture & engineering decisions',
          items: project.decisions,
        ),
        if (project.planned.isNotEmpty)
          _Details(title: 'Planned, not implemented', items: project.planned),
        if (!wide) ...[
          Divider(color: colors.outlineVariant),
          const SizedBox(height: 16),
          _relatedProjects(context),
          const SizedBox(height: 24),
        ],
        const SizedBox(height: 70),
      ],
    );
    return Scaffold(
      floatingActionButton: const AssistantLauncher(),
      body: SafeArea(
        child: ViewportReveals(
          child: SingleChildScrollView(
            key: PageStorageKey('case-study-${project.slug}'),
            child: PortfolioContainer(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: content),
                  if (wide) ...[
                    const SizedBox(width: 32),
                    SizedBox(
                      width: 250,
                      child: Padding(
                        padding: const EdgeInsets.only(top: 32),
                        child: Container(
                          padding: const EdgeInsets.all(18),
                          decoration: BoxDecoration(
                            color: colors.surfaceContainer,
                            border: Border.all(color: colors.outlineVariant),
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: _relatedProjects(context),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ProjectIntroduction extends StatelessWidget {
  const _ProjectIntroduction({required this.project});

  final PersonalProject project;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          project.category,
          style: theme.textTheme.labelLarge?.copyWith(
            color: theme.colorScheme.primary,
          ),
        ),
        const SizedBox(height: 8),
        Semantics(
          headingLevel: 1,
          child: Text(project.name, style: theme.textTheme.displaySmall),
        ),
        const SizedBox(height: 10),
        Text(project.summary, style: theme.textTheme.bodyLarge),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 4,
          children: [
            for (final technology in project.stack)
              HoverLift(distance: 2, child: Chip(label: Text(technology))),
          ],
        ),
        const SizedBox(height: 6),
        ExternalLink(label: 'View on GitHub', url: project.githubUrl),
      ],
    );
  }
}

class _Details extends StatelessWidget {
  const _Details({required this.title, required this.items});

  final String title;
  final List<String> items;

  @override
  Widget build(BuildContext context) => SectionFrame(
    title: title,
    compact: true,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 8,
      children: [
        for (final item in items)
          RevealOnEntry(
            child: HoverLift(
              distance: 2,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Padding(
                    padding: EdgeInsets.only(top: 6, right: 12),
                    child: Icon(Icons.circle, size: 7),
                  ),
                  Expanded(
                    child: Text(
                      item,
                      style: Theme.of(context).textTheme.bodyLarge,
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    ),
  );
}
