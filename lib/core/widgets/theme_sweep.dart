import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

import 'motion_preferences.dart';

/// Reveals the new theme from its toggle without remounting the navigator.
class ThemeSweep extends StatefulWidget {
  const ThemeSweep({
    super.key,
    required this.dark,
    required this.color,
    required this.child,
  });

  final bool dark;
  final Color color;
  final Widget child;

  static void change(BuildContext buttonContext, VoidCallback applyTheme) {
    final owner = buttonContext.findAncestorStateOfType<_ThemeSweepState>();
    final button = buttonContext.findRenderObject();
    if (owner == null ||
        button is! RenderBox ||
        prefersReducedMotion(buttonContext)) {
      applyTheme();
      return;
    }
    owner._change(
      button.localToGlobal(button.size.center(Offset.zero)),
      applyTheme,
    );
  }

  @override
  State<ThemeSweep> createState() => _ThemeSweepState();
}

class _ThemeSweepState extends State<ThemeSweep>
    with SingleTickerProviderStateMixin {
  final _captureKey = GlobalKey();
  late final _opening = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 540),
    value: 1,
  )..addStatusListener(_onStatus);
  ui.Image? _previous;
  Offset _origin = Offset.zero;
  bool _capturing = false;

  Future<void> _change(Offset globalOrigin, VoidCallback applyTheme) async {
    if (_capturing || _previous != null) return;
    _capturing = true;
    try {
      await WidgetsBinding.instance.endOfFrame;
      if (!mounted) return;
      final boundary =
          _captureKey.currentContext!.findRenderObject()
              as RenderRepaintBoundary;
      final ratio = math.min(
        1.0,
        math.sqrt(2000000 / (boundary.size.width * boundary.size.height)),
      );
      final image = await boundary.toImage(pixelRatio: ratio);
      if (!mounted) {
        image.dispose();
        return;
      }
      _origin = boundary.globalToLocal(globalOrigin);
      setState(() => _previous = image);
      applyTheme();
    } on Exception {
      if (mounted) applyTheme();
    } finally {
      _capturing = false;
    }
  }

  void _releaseImage() {
    final previous = _previous;
    _previous = null;
    if (previous != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) => previous.dispose());
    }
  }

  void _onStatus(AnimationStatus status) {
    if (status == AnimationStatus.completed && mounted) {
      setState(_releaseImage);
    }
  }

  @override
  void didUpdateWidget(covariant ThemeSweep oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.dark != oldWidget.dark && _previous != null) {
      if (prefersReducedMotion(context)) {
        _releaseImage();
      } else {
        _opening.forward(from: 0);
      }
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (prefersReducedMotion(context)) {
      _opening.stop();
      _releaseImage();
    }
  }

  @override
  void dispose() {
    _opening.dispose();
    _previous?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.expand,
    children: [
      RepaintBoundary(key: _captureKey, child: widget.child),
      if (_previous case final image?)
        IgnorePointer(
          child: ExcludeSemantics(
            child: RepaintBoundary(
              child: CustomPaint(
                painter: _ThemeOpening(image, _origin, _opening),
              ),
            ),
          ),
        ),
    ],
  );
}

class _ThemeOpening extends CustomPainter {
  _ThemeOpening(this.image, this.origin, this.opening)
    : super(repaint: opening);

  final ui.Image image;
  final Offset origin;
  final Animation<double> opening;

  @override
  void paint(Canvas canvas, Size size) {
    final bounds = Offset.zero & size;
    final radius = [
      Offset.zero,
      Offset(size.width, 0),
      Offset(0, size.height),
      Offset(size.width, size.height),
    ].map((corner) => (corner - origin).distance).reduce(math.max);
    final cutout = Path()
      ..fillType = PathFillType.evenOdd
      ..addRect(bounds)
      ..addOval(
        Rect.fromCircle(
          center: origin,
          radius: (radius + 2) * Curves.easeInOutCubic.transform(opening.value),
        ),
      );
    canvas.save();
    canvas.clipPath(cutout);
    canvas.drawImageRect(
      image,
      Rect.fromLTWH(0, 0, image.width.toDouble(), image.height.toDouble()),
      bounds,
      Paint()..filterQuality = FilterQuality.low,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _ThemeOpening oldDelegate) =>
      image != oldDelegate.image || origin != oldDelegate.origin;
}
