import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/di/dependencies.dart';
import '../../../core/widgets/hover_lift.dart';
import '../../../core/widgets/viewport_reveals.dart';
import '../../../shared/content/portfolio_content.dart';
import '../domain/contact_repository.dart';
import 'contact_bloc.dart';
import 'contact_form.dart';
import '../../../shared/widgets/external_link.dart';
import '../../../shared/widgets/section_frame.dart';

class ContactSection extends StatelessWidget {
  const ContactSection({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final configured = dependencies<ContactRepository>().isConfigured;
    const publicEmail = String.fromEnvironment('CONTACT_PUBLIC_EMAIL');
    final form = BlocProvider(
      create: (_) => dependencies<ContactBloc>(),
      child: const RevealOnEntry(
        fade: false,
        child: HoverLift(distance: 2, child: ContactForm()),
      ),
    );
    final description = RevealOnEntry(
      child: HoverLift(
        distance: 2,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 12,
          children: [
            Text(
              'Have a Flutter role or a project in mind?',
              style: theme.textTheme.headlineSmall,
            ),
            Text(
              configured
                  ? 'Tell me what you’re working on and how I can reach you.'
                  : 'The contact form is not available yet. You can find my public work on GitHub.',
              style: theme.textTheme.bodyLarge?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            if (ContactLimits.validate(
                  publicEmail,
                  ContactLimits.email,
                  email: true,
                ) ==
                null)
              ExternalLink(
                label: publicEmail,
                url: Uri(scheme: 'mailto', path: publicEmail).toString(),
              ),
            ExternalLink(label: 'GitHub', url: portfolioIdentity.githubUrl),
          ],
        ),
      ),
    );
    return SectionFrame(
      title: 'Contact',
      child: LayoutBuilder(
        builder: (context, box) => box.maxWidth >= 800
            ? Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: description),
                  const SizedBox(width: 48),
                  Expanded(child: form),
                ],
              )
            : Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 22,
                children: [description, form],
              ),
      ),
    );
  }
}
