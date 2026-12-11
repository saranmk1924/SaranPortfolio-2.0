import 'package:material_ui/material_ui.dart';

import 'glacier_facets.dart';

import '../../../core/widgets/hover_lift.dart';
import '../../../core/widgets/viewport_reveals.dart';
import '../../../shared/content/portfolio_content.dart';
import '../../../shared/widgets/section_frame.dart';

class SkillsSection extends StatelessWidget {
  const SkillsSection({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SectionFrame(
      title: 'Technical Skills',
      child: LayoutBuilder(
        builder: (context, box) {
          final columns = box.maxWidth >= 960
              ? 3
              : (box.maxWidth >= 520 ? 2 : 1);
          const gap = 14.0;
          return Wrap(
            spacing: gap,
            runSpacing: gap,
            children: [
              for (final (index, group) in skillGroups.entries.indexed)
                RevealOnEntry(
                  child: HoverLift(
                    child: Container(
                      width: (box.maxWidth - gap * (columns - 1)) / columns,

                      decoration: BoxDecoration(
                        color: theme.colorScheme.surface,
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [
                            Color.alphaBlend(
                              [
                                const Color(0xff43a7c4),
                                const Color(0xff729cc9),
                                const Color(0xff5dafab),
                              ][index % 3].withValues(
                                alpha: theme.brightness == Brightness.dark
                                    ? 0.24
                                    : 0.20,
                              ),
                              theme.colorScheme.surface,
                            ),
                            theme.colorScheme.surfaceContainer,
                          ],
                        ),
                        border: Border.all(
                          color: theme.colorScheme.outlineVariant,
                        ),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: CustomPaint(
                        painter: GlacierFacets(
                          color: theme.colorScheme.primary,
                          variant: index,
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(20),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            spacing: 8,
                            children: [
                              Semantics(
                                headingLevel: 3,
                                child: Text(
                                  group.key,
                                  style: theme.textTheme.titleMedium,
                                ),
                              ),
                              Text(
                                group.value.join(' · '),
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  color: theme.colorScheme.onSurface,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}
