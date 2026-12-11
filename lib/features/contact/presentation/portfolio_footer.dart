import 'package:material_ui/material_ui.dart';

import '../../../core/widgets/viewport_reveals.dart';
import '../../../shared/content/portfolio_content.dart';
import '../../../shared/widgets/external_link.dart';

/// Direct channels stay available when the hosted contact form hits its quota.
class PortfolioFooter extends StatelessWidget {
  const PortfolioFooter({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Divider(height: 1, color: colors.outlineVariant),
        const SizedBox(height: 24),
        RevealOnEntry(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Connect directly',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 6),
              Text(
                'If the form is unavailable, reach me through these links.',
                style: Theme.of(context).textTheme.bodyMedium
                    ?.copyWith(color: colors.onSurfaceVariant),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 14,
                runSpacing: 8,
                children: [
                  ExternalLink(
                    label: portfolioContact.email,
                    copyText: portfolioContact.email,
                    icon: Icons.email_outlined,
                  ),
                  if (portfolioContact.phone case final phone?)
                    ExternalLink(
                      label: phone,
                      copyText: phone,
                      icon: Icons.phone_outlined,
                    ),
                  ExternalLink(
                    label: 'GitHub',
                    url: portfolioIdentity.githubUrl,
                    icon: Icons.code,
                  ),
                  if (portfolioContact.linkedinUrl case final linkedinUrl?)
                    ExternalLink(
                      label: 'LinkedIn',
                      url: linkedinUrl,
                      icon: Icons.work_outline,
                    ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 28),
      ],
    );
  }
}
