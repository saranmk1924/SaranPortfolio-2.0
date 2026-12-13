import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/services.dart';

import 'copy_fallback_stub.dart'
    if (dart.library.js_interop) 'copy_fallback_web.dart'
    as fallback;

Future<bool> copyToClipboard(String text) async {
  final tryLegacyFirst =
      kIsWeb && (!fallback.isSecureContext || fallback.hasTouchInput);
  // Use the original tap on touch browsers before awaiting a clipboard call.
  if (tryLegacyFirst && fallback.legacyCopy(text)) return true;
  if (kIsWeb && !fallback.isSecureContext) {
    return false;
  }
  try {
    await Clipboard.setData(ClipboardData(text: text));
    return true;
  } on Exception {
    return kIsWeb && !tryLegacyFirst && fallback.legacyCopy(text);
  }
}
