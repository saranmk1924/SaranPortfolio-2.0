import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../domain/contact_repository.dart';
import 'contact_bloc.dart';

class ContactForm extends StatefulWidget {
  const ContactForm({super.key});

  @override
  State<ContactForm> createState() => _ContactFormState();
}

class _ContactFormState extends State<ContactForm> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _subject = TextEditingController();
  final _message = TextEditingController();
  String? _hoveredField;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _subject.dispose();
    _message.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_form.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    context.read<ContactBloc>().add(
      SendContact((
        name: _name.text.trim(),
        email: _email.text.trim(),
        subject: _subject.text.trim(),
        message: _message.text.trim(),
      )),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final configured = context.read<ContactBloc>().isConfigured;
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: colors.surfaceContainer,
        border: Border.all(color: colors.outlineVariant),
        borderRadius: BorderRadius.circular(20),
      ),
      child: BlocConsumer<ContactBloc, ContactState>(
        listenWhen: (_, state) => state.status == ContactStatus.accepted,
        listener: (_, _) {
          _form.currentState?.reset();
          _name.clear();
          _email.clear();
          _subject.clear();
          _message.clear();
        },
        builder: (context, state) {
          final sending = state.status == ContactStatus.sending;
          final enabled = configured && !sending;
          final feedback = switch (state.status) {
            ContactStatus.sending => 'Sending your message…',
            ContactStatus.accepted => 'Your message was submitted.',
            ContactStatus.failed =>
              state.error ?? 'Could not submit your message. Please retry.',
            ContactStatus.idle =>
              configured ? null : 'Email sending is not available yet.',
          };
          return Form(
            key: _form,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 14,
              children: [
                if (!configured && feedback != null) Text(feedback),
                _field(
                  label: 'Name',
                  controller: _name,
                  length: ContactLimits.name,
                  enabled: enabled,
                  autofill: AutofillHints.name,
                ),
                _field(
                  label: 'Email',
                  controller: _email,
                  length: ContactLimits.email,
                  enabled: enabled,
                  email: true,
                  autofill: AutofillHints.email,
                ),
                _field(
                  label: 'Subject',
                  controller: _subject,
                  length: ContactLimits.subject,
                  enabled: enabled,
                ),
                _field(
                  label: 'Message',
                  controller: _message,
                  length: ContactLimits.message,
                  enabled: enabled,
                  lines: 4,
                ),
                if (configured && feedback != null)
                  Semantics(
                    liveRegion: true,
                    child: Text(
                      feedback,
                      style: TextStyle(
                        color: state.status == ContactStatus.failed
                            ? colors.error
                            : colors.onSurface,
                      ),
                    ),
                  ),
                Align(
                  alignment: Alignment.centerLeft,
                  child: FilledButton(
                    onPressed: enabled ? _submit : null,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      spacing: 10,
                      children: [
                        if (sending)
                          const SizedBox.square(
                            dimension: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          ),
                        const Text('Send message'),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _field({
    required String label,
    required TextEditingController controller,
    required int length,
    required bool enabled,
    bool email = false,
    int lines = 1,
    String? autofill,
  }) {
    final colors = Theme.of(context).colorScheme;
    final errorColor = enabled && _hoveredField == label
        ? Color.lerp(colors.error, colors.onSurface, 0.22)!
        : colors.error;

    return MouseRegion(
      onEnter: (_) => setState(() => _hoveredField = label),
      onExit: (_) {
        if (_hoveredField == label) setState(() => _hoveredField = null);
      },
      child: TextFormField(
        controller: controller,
        autovalidateMode: AutovalidateMode.onUserInteraction,
        enabled: enabled,
        maxLength: length,
        maxLines: lines,
        keyboardType: email
            ? TextInputType.emailAddress
            : (lines > 1 ? TextInputType.multiline : TextInputType.text),
        textInputAction: lines > 1
            ? TextInputAction.newline
            : TextInputAction.next,
        autofillHints: autofill == null ? null : [autofill],
        validator: (value) => ContactLimits.validate(
          value,
          length,
          email: email,
          multiline: lines > 1,
        ),
        decoration: InputDecoration(
          labelText: '$label *',
          labelStyle: WidgetStateTextStyle.resolveWith(
            (states) => states.contains(WidgetState.error)
                ? TextStyle(color: errorColor)
                : const TextStyle(),
          ),
          errorStyle: TextStyle(color: errorColor),
          alignLabelWithHint: lines > 1,
          counterText: lines == 1 ? '' : null,
          border: const OutlineInputBorder(),
          errorBorder: OutlineInputBorder(
            borderSide: BorderSide(color: errorColor),
          ),
          focusedErrorBorder: OutlineInputBorder(
            borderSide: BorderSide(color: errorColor, width: 2),
          ),
        ),
      ),
    );
  }
}
