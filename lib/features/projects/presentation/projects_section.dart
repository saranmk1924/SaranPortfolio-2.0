import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/widgets/hover_lift.dart';
import '../../../core/widgets/viewport_reveals.dart';
import '../../../shared/content/portfolio_content.dart';
import '../../../shared/widgets/section_frame.dart';

class ProjectsSection extends StatelessWidget {
  const ProjectsSection({super.key});

  @override
  Widget build(BuildContext context) => SectionFrame(
    title: 'Personal Projects',
    child: LayoutBuilder(
      builder: (context, box) {
        final columns = box.maxWidth >= 960 ? 3 : (box.maxWidth >= 640 ? 2 : 1);
        const gap = 16.0;
        final cardWidth = (box.maxWidth - gap * (columns - 1)) / columns;
        return Column(
          children: [
            for (
              var start = 0;
              start < personalProjects.length;
              start += columns
            ) ...[
              if (start > 0) const SizedBox(height: gap),
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (var column = 0; column < columns; column++) ...[
                      if (column > 0) const SizedBox(width: gap),
                      SizedBox(
                        width: cardWidth,
                        child: start + column < personalProjects.length
                            ? RevealOnEntry(
                                delay: Duration(
                                  milliseconds:
                                      (start + column).clamp(0, 2) * 34,
                                ),
                                child: HoverLift(
                                  child: _ProjectCard(
                                    project: personalProjects[start + column],
                                  ),
                                ),
                              )
                            : null,
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ],
        );
      },
    ),
  );
}

class _ProjectCard extends StatelessWidget {
  const _ProjectCard({required this.project});

  final PersonalProject project;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(20),
      side: BorderSide(color: colors.outlineVariant),
    );
    return Material(
      color: colors.surfaceContainer,
      shape: shape,
      clipBehavior: Clip.antiAlias,
      child: Semantics(
        button: true,
        label: 'Open ${project.name}',
        child: InkWell(
          hoverColor: colors.primary.withValues(alpha: 0.08),
          focusColor: colors.primary.withValues(alpha: 0.22),
          onTap: () => context.goNamed(
            'project',
            pathParameters: {'slug': project.slug},
          ),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        project.category,
                        style: theme.textTheme.labelLarge?.copyWith(
                          color: colors.primary,
                        ),
                      ),
                    ),
                    Icon(Icons.arrow_outward, size: 19, color: colors.primary),
                  ],
                ),
                const SizedBox(height: 15),
                Semantics(
                  container: true,
                  headingLevel: 3,
                  child: Text(
                    project.name,
                    style: theme.textTheme.headlineSmall,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  project.summary,
                  style: theme.textTheme.bodyLarge?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 13),
                const Spacer(),
                Text(
                  project.stack.take(3).join(' · '),
                  style: theme.textTheme.labelMedium,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
