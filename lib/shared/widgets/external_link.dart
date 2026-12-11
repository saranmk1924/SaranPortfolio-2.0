import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/link.dart';
import 'package:url_launcher/url_launcher.dart';

class ExternalLink extends StatelessWidget {
  const ExternalLink({super.key, required this.label, required this.url});

  final String label;
  final String url;

  Future<void> _open(BuildContext context) async {
    try {
      if (await launchUrl(Uri.parse(url))) return;
    } on Exception {
      // Show the same actionable message for unsupported and failed launches.
    }
    if (context.mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Could not open $label.')));
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!kIsWeb) return _button(() => _open(context));
    return Link(
      uri: Uri.parse(url),
      target: LinkTarget.blank,
      builder: (context, followLink) => _button(followLink),
    );
  }

  Widget _button(VoidCallback? onPressed) => TextButton.icon(
    onPressed: onPressed,
    icon: const Icon(Icons.north_east, size: 16),
    label: Text(label),
  );
}
