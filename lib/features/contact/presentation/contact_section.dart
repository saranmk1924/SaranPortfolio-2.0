import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/di/dependencies.dart';
import '../../../core/widgets/hover_lift.dart';
import '../../../core/widgets/viewport_reveals.dart';
import '../domain/contact_repository.dart';
import 'contact_bloc.dart';
import 'contact_form.dart';
import '../../../shared/widgets/section_frame.dart';

class ContactSection extends StatelessWidget {
  const ContactSection({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final configured = dependencies<ContactRepository>().isConfigured;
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
          ],
        ),
      ),
    );
    return SectionFrame(
      title: 'Contact',
      child: LayoutBuilder(
        builder: (context, box) {
          final wide = box.maxWidth >= 800;
          return Flex(
            direction: wide ? Axis.horizontal : Axis.vertical,
            mainAxisSize: wide ? MainAxisSize.max : MainAxisSize.min,
            crossAxisAlignment: wide
                ? CrossAxisAlignment.start
                : CrossAxisAlignment.stretch,
            spacing: wide ? 48 : 22,
            children: [
              Expanded(flex: wide ? 1 : 0, child: description),
              Expanded(flex: wide ? 1 : 0, child: form),
            ],
          );
        },
      ),
    );
  }
}
