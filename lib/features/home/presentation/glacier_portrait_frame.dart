import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../core/widgets/motion_preferences.dart';

class GlacierPortraitFrame extends StatefulWidget {
  const GlacierPortraitFrame({super.key, required this.child});
  final Widget child;

  @override
  State<GlacierPortraitFrame> createState() => _GlacierPortraitFrameState();
}

class _GlacierPortraitFrameState extends State<GlacierPortraitFrame> {
  Offset _tilt = Offset.zero;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final reduced = prefersReducedMotion(context);
    return LayoutBuilder(
      builder: (context, bounds) {
        return MouseRegion(
          onHover: reduced
              ? null
              : (event) {
                  final frame = context.findRenderObject() as RenderBox;
                  final next = Offset(
                    (event.localPosition.dx / frame.size.width * 2 - 1).clamp(
                      -1,
                      1,
                    ),
                    (event.localPosition.dy / frame.size.height * 2 - 1).clamp(
                      -1,
                      1,
                    ),
                  );
                  if ((next - _tilt).distance > 0.04) {
                    setState(() => _tilt = next);
                  }
                },
          onExit: (_) => setState(() => _tilt = Offset.zero),
          child: TweenAnimationBuilder<Offset>(
            tween: Tween(end: reduced ? Offset.zero : _tilt),
            duration: reduced
                ? Duration.zero
                : const Duration(milliseconds: 200),
            curve: Curves.easeOutCubic,
            child: Container(
              padding: const EdgeInsets.all(3),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(25),
                border: Border.all(color: colors.primary, width: 2),
                color: colors.surfaceContainerHigh,
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(20),
                child: widget.child,
              ),
            ),
            builder: (_, tilt, child) => Transform(
              alignment: Alignment.center,
              transform: Matrix4.identity()
                ..setEntry(3, 2, 0.0008)
                ..rotateX(-tilt.dy * math.pi / 10)
                ..rotateY(tilt.dx * math.pi / 10),
              child: child,
            ),
          ),
        );
      },
    );
  }
}
