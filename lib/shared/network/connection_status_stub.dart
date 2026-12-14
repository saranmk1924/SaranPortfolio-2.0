import 'package:flutter/foundation.dart';

final ValueListenable<bool> connectionStatus = ValueNotifier(true);

bool get isBrowserOnline => connectionStatus.value;
