import 'package:material_ui/material_ui.dart';

import '../../../core/widgets/portfolio_layout.dart';
import '../../../core/widgets/viewport_reveals.dart';
import 'glacier_portrait_frame.dart';
import 'technology_orbit.dart';
import '../../../shared/content/portfolio_content.dart';
import '../../../shared/widgets/external_link.dart';

class PortfolioHero extends StatelessWidget {
  const PortfolioHero({super.key, this.onWork, this.onContact});

  final VoidCallback? onWork;
  final VoidCallback? onContact;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final width = PortfolioWidth.of(context);
    final wide = width == PortfolioWidth.expanded;
    final roleSize = switch (width) {
      PortfolioWidth.compact => 20.0,
      PortfolioWidth.medium => 24.0,
      PortfolioWidth.expanded =>
        MediaQuery.sizeOf(context).width >= 1600 ? 28.0 : 26.0,
    };
    final intro = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          portfolioIdentity.role,
          style: theme.textTheme.labelLarge?.copyWith(
            color: colors.primary,
            letterSpacing: 1.4,
            fontSize: roleSize,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 10),
        Semantics(
          headingLevel: 1,
          child: Text(
            portfolioIdentity.name,
            style: wide
                ? theme.textTheme.displayLarge
                : theme.textTheme.displaySmall,
          ),
        ),
        const SizedBox(height: 16),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 500),
          child: Text(
            portfolioIntroduction,
            style: theme.textTheme.bodyLarge?.copyWith(
              color: colors.onSurfaceVariant,
            ),
          ),
        ),
        const SizedBox(height: 20),
        Wrap(
          spacing: 12,
          runSpacing: 10,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            if (onWork != null)
              FilledButton.icon(
                onPressed: onWork,
                icon: const Icon(Icons.arrow_downward, size: 18),
                label: const Text('Explore My Work'),
              ),
            if (onContact != null)
              OutlinedButton(
                onPressed: onContact,
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(48, 48),
                ),
                child: const Text('Contact Me'),
              ),
          ],
        ),
        const SizedBox(height: 12),
        ExternalLink(label: 'GitHub', url: portfolioIdentity.githubUrl),
      ],
    );
    final image = Align(
      alignment: wide ? Alignment.centerRight : Alignment.centerLeft,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: wide ? 584 : 528),
        child: PortraitTechnologyRing(
          child: GlacierPortraitFrame(
            child: AspectRatio(
              aspectRatio: 1442 / 1294,
              child: Image.asset(
                'assets/saran_profile.jpeg',
                fit: BoxFit.contain,
                semanticLabel: 'Portrait of ${portfolioIdentity.name}',
              ),
            ),
          ),
        ),
      ),
    );
    return Padding(
      padding: EdgeInsets.only(top: wide ? 34 : 24, bottom: wide ? 48 : 34),
      child: wide
          ? Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: RevealOnEntry(
                    fromRight: false,
                    delay: const Duration(milliseconds: 180),
                    child: intro,
                  ),
                ),
                const SizedBox(width: 48),
                Expanded(
                  child: RevealOnEntry(
                    fromRight: true,
                    delay: const Duration(milliseconds: 280),
                    child: image,
                  ),
                ),
              ],
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                RevealOnEntry(
                  fromRight: false,
                  delay: const Duration(milliseconds: 180),
                  child: intro,
                ),
                const SizedBox(height: 20),
                RevealOnEntry(fromRight: true, child: image),
              ],
            ),
    );
  }
}
