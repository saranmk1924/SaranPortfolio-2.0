import 'package:flutter/foundation.dart';
import 'package:web/web.dart' as web;

import 'dart:js_interop';

// Browser offline is a useful early signal, not proof of service reachability.
final ValueListenable<bool> connectionStatus = _createStatus();

ValueNotifier<bool> _createStatus() {
  final status = ValueNotifier(web.window.navigator.onLine);
  web.window.addEventListener(
    'online',
    ((web.Event _) {
      status.value = true;
    }).toJS,
  );
  web.window.addEventListener(
    'offline',
    ((web.Event _) {
      status.value = false;
    }).toJS,
  );
  return status;
}

bool get isBrowserOnline => web.window.navigator.onLine;
