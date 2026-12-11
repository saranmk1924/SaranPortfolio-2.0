import 'package:material_ui/material_ui.dart';

import '../../../core/widgets/hover_lift.dart';
import '../../../core/widgets/viewport_reveals.dart';
import '../../../shared/content/portfolio_content.dart';
import '../../../shared/widgets/section_frame.dart';

class ExperienceSection extends StatelessWidget {
  const ExperienceSection({super.key});

  @override
  Widget build(BuildContext context) => SectionFrame(
    title: 'Professional Experience',
    bottomSpacing: 12,
    child: Column(
      children: [
        for (final (index, project) in professionalProjects.indexed)
          RevealOnEntry(
            child: HoverLift(
              child: _ExperienceRow(
                project: project,
                showDivider: index < professionalProjects.length - 1,
              ),
            ),
          ),
      ],
    ),
  );
}

class _ExperienceRow extends StatelessWidget {
  const _ExperienceRow({required this.project, required this.showDivider});

  final ProfessionalProject project;
  final bool showDivider;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final name = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 6,
      children: [
        Semantics(
          headingLevel: 3,
          child: Text(project.name, style: theme.textTheme.titleLarge),
        ),
        Text(
          project.stack,
          style: theme.textTheme.labelLarge?.copyWith(
            color: theme.colorScheme.primary,
          ),
        ),
      ],
    );
    final description = Text(
      project.description,
      style: theme.textTheme.bodyLarge?.copyWith(
        color: theme.colorScheme.onSurfaceVariant,
      ),
    );
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border(
          bottom: showDivider
              ? BorderSide(color: theme.colorScheme.outlineVariant)
              : BorderSide.none,
        ),
      ),
      child: Padding(
        padding: EdgeInsets.only(top: 16, bottom: showDivider ? 16 : 6),
        child: LayoutBuilder(
          builder: (context, box) => box.maxWidth >= 680
              ? Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(width: 270, child: name),
                    Expanded(child: description),
                  ],
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: 8,
                  children: [name, description],
                ),
        ),
      ),
    );
  }
}
