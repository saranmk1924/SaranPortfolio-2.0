import 'package:material_ui/material_ui.dart';

import '../../../core/widgets/hover_lift.dart';
import '../../../core/widgets/viewport_reveals.dart';
import '../../../shared/content/portfolio_content.dart';
import '../../../shared/widgets/section_frame.dart';

class AboutSection extends StatelessWidget {
  const AboutSection({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final style = theme.textTheme.bodyLarge?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    return SectionFrame(
      title: 'About Me',
      bottomSpacing: 12,
      child: Align(
        alignment: Alignment.centerLeft,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 750),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 10,
            children: [
              for (final paragraph in portfolioAbout)
                RevealOnEntry(
                  child: HoverLift(
                    distance: 2,
                    child: Text(paragraph, style: style),
                  ),
                ),
              ExpansionTile(
                key: const PageStorageKey<String>('education-training-details'),
                tilePadding: EdgeInsets.zero,
                title: Text(
                  'Education',
                  style: theme.textTheme.bodyLarge?.copyWith(
                    color: theme.colorScheme.onSurface,
                  ),
                ),
                childrenPadding: EdgeInsets.zero,
                shape: const Border(),
                collapsedShape: const Border(),
                children: [
                  for (final (index, fact) in educationFacts.indexed)
                    Padding(
                      padding: EdgeInsets.only(
                        bottom: index == educationFacts.length - 1 ? 0 : 10,
                      ),
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: Text(fact, style: style),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
