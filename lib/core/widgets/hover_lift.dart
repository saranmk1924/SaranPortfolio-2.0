import 'package:flutter/widgets.dart';

import 'motion_preferences.dart';

/// Translates only the paint; the hover target keeps its original hit box.
class HoverLift extends StatefulWidget {
  const HoverLift({super.key, required this.child, this.distance = 4});

  final Widget child;
  final double distance;

  @override
  State<HoverLift> createState() => _HoverLiftState();
}

class _HoverLiftState extends State<HoverLift> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final reduce = prefersReducedMotion(context);
    return MouseRegion(
      onEnter: reduce ? null : (_) => setState(() => _hovered = true),
      onExit: (_) {
        if (_hovered) setState(() => _hovered = false);
      },
      child: TweenAnimationBuilder<double>(
        tween: Tween(end: !reduce && _hovered ? -widget.distance : 0),
        duration: reduce ? Duration.zero : const Duration(milliseconds: 160),
        curve: Curves.easeOutCubic,
        child: widget.child,
        builder: (_, offset, child) => Transform.translate(
          offset: Offset(0, offset),
          transformHitTests: false,
          child: child,
        ),
      ),
    );
  }
}
