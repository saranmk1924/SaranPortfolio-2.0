import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:flutter/foundation.dart' show kIsWeb;

import 'copy_fallback_stub.dart'
    if (dart.library.js_interop) 'copy_fallback_web.dart'
    as copy_fallback;

class ExternalLink extends StatefulWidget {
  const ExternalLink({
    super.key,
    required this.label,
    this.url,
    this.copyText,
    this.icon = Icons.north_east,
  }) : assert(
         url != null || copyText != null,
         'Provide either a url to open or copyText to copy.',
       );

  final String label;

  /// Opened in a new tab on web, or the system handler elsewhere.
  /// Ignored when [copyText] is set.
  final String? url;

  /// When set, tapping copies this text and briefly shows "Copied!" on the
  /// button itself instead of navigating anywhere.
  final String? copyText;

  final IconData icon;

  @override
  State<ExternalLink> createState() => _ExternalLinkState();
}

class _ExternalLinkState extends State<ExternalLink> {
  static const _copiedDuration = Duration(seconds: 2);

  bool _copied = false;
  Timer? _resetTimer;

  @override
  void dispose() {
    _resetTimer?.cancel();
    super.dispose();
  }

  bool _failed = false;

  /// Legacy copy for insecure (http) origins. Must run synchronously in a tap.
  bool _legacyCopy(String text) {
    return copy_fallback.legacyCopy(text);
  }

  Future<void> _copy() async {
    final text = widget.copyText!;
    var ok = false;

    if (kIsWeb && !copy_fallback.isSecureContext) {
      // No await before this, so the browser still sees a direct tap.
      ok = _legacyCopy(text);
    } else {
      try {
        await Clipboard.setData(ClipboardData(text: text));
        ok = true;
      } catch (_) {
        ok = kIsWeb && _legacyCopy(text);
      }
    }

    if (!mounted) return;
    setState(() {
      _copied = ok;
      _failed = !ok;
    });
    _resetTimer?.cancel();
    _resetTimer = Timer(_copiedDuration, () {
      if (mounted) setState(() => _copied = _failed = false);
    });
  }

  Future<void> _open() async {
    try {
      final opened = await launchUrl(
        Uri.parse(widget.url!),
        mode: LaunchMode.externalApplication,
        webOnlyWindowName: '_blank',
      );
      if (opened) return;
    } on Exception {
      // Fall through to the snackbar below.
    }
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text('Could not open ${widget.label}.')),
      );
  }

  @override
  Widget build(BuildContext context) {
    final showingFeedback = _copied || _failed;
    return TextButton.icon(
      onPressed: widget.copyText != null ? _copy : _open,
      icon: Icon(
        _copied ? Icons.check : (_failed ? Icons.error_outline : widget.icon),
        size: 18,
      ),
      label: Stack(
        alignment: Alignment.centerLeft,
        children: [
          Opacity(opacity: showingFeedback ? 0 : 1, child: Text(widget.label)),
          if (showingFeedback) Text(_copied ? 'Copied!' : 'Copy failed'),
        ],
      ),
    );
  }
}
