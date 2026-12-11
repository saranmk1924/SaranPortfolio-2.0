import 'package:flutter/widgets.dart';

bool prefersReducedMotion(BuildContext context) =>
    MediaQuery.reduceMotionOf(context) ||
    MediaQuery.disableAnimationsOf(context);
