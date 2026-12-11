import 'dart:math' as math;
import 'dart:ui' show PointerDeviceKind;

import 'package:flutter/gestures.dart' show PointerHoverEvent;
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';

import 'motion_preferences.dart';

typedef _Flake = ({
  Offset position,
  Duration createdAt,
  double drift,
  double radius,
  double spin,
});

class GlacierSnowTrail extends StatefulWidget {
  const GlacierSnowTrail({super.key, required this.color, required this.child});

  final Color color;
  final Widget child;

  @override
  State<GlacierSnowTrail> createState() => _GlacierSnowTrailState();
}

class _GlacierSnowTrailState extends State<GlacierSnowTrail>
    with SingleTickerProviderStateMixin {
  static const _life = Duration(milliseconds: 720);
  static const _spacing = Duration(milliseconds: 24);
  final _frame = ValueNotifier(Duration.zero);
  final _flakes = <_Flake>[];
  late final Ticker _ticker = createTicker(_tick);
  Duration? _lastFlake;
  int _emitted = 0;

  void _tick(Duration now) {
    _flakes.removeWhere((flake) => now - flake.createdAt >= _life);
    _frame.value = now;
    if (_flakes.isEmpty) {
      _ticker.stop();
      _lastFlake = null;
    }
  }

  void _hover(PointerHoverEvent event) {
    if (event.kind != PointerDeviceKind.mouse ||
        event.delta.distanceSquared < 1) {
      return;
    }
    final now = _ticker.isActive ? _frame.value : Duration.zero;
    if (_lastFlake case final last? when now - last < _spacing) return;
    for (var i = 0; i < 2; i++) {
      if (_flakes.length >= 40) _flakes.removeAt(0);
      final sequence = _emitted++;
      _flakes.add((
        position:
            event.localPosition + Offset(i == 0 ? -5 : 6, i == 0 ? 3 : -4),
        createdAt: now,
        drift: (event.delta.dx.isNegative ? 15 : -15) + (sequence % 5 - 2) * 3,
        radius: i == 0 ? 4.8 : 2.0,
        spin: sequence * 0.7,
      ));
    }
    _lastFlake = now;
    if (!_ticker.isActive) {
      _frame.value = Duration.zero;
      _ticker.start();
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (prefersReducedMotion(context)) {
      _ticker.stop();
      _flakes.clear();
      _lastFlake = null;
    }
  }

  @override
  void dispose() {
    _ticker.dispose();
    _frame.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduced = prefersReducedMotion(context);
    return Listener(
      onPointerHover: reduced ? null : _hover,
      child: Stack(
        fit: StackFit.expand,
        children: [
          widget.child,
          if (!reduced)
            IgnorePointer(
              child: RepaintBoundary(
                child: CustomPaint(
                  painter: _SnowPainter(_frame, _flakes, _life, widget.color),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _SnowPainter extends CustomPainter {
  _SnowPainter(this.frame, this.flakes, this.life, this.color)
    : super(repaint: frame);

  final ValueNotifier<Duration> frame;
  final List<_Flake> flakes;
  final Duration life;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    if (flakes.isEmpty) return;
    final paint = Paint()
      ..strokeWidth = 1
      ..strokeCap = StrokeCap.round;
    for (final flake in flakes) {
      final t =
          (frame.value - flake.createdAt).inMicroseconds / life.inMicroseconds;
      if (t < 0 || t >= 1) continue;
      final p = flake.position + Offset(flake.drift * t, 24 * t);
      final radius = flake.radius * (1 - 0.35 * t);
      paint.color = color.withValues(alpha: 0.85 * (1 - t));
      for (var arm = 0; arm < 3; arm++) {
        final angle = arm * math.pi / 3 + t + flake.spin;
        final spoke = Offset(math.cos(angle), math.sin(angle)) * radius;
        canvas.drawLine(p - spoke, p + spoke, paint);
        if (flake.radius > 3) {
          for (final sign in [-1.0, 1.0]) {
            final tip = p + spoke * sign * 0.65;
            final branch = Offset(-spoke.dy, spoke.dx) * 0.28;
            canvas.drawLine(tip, tip - spoke * sign * 0.25 + branch, paint);
            canvas.drawLine(tip, tip - spoke * sign * 0.25 - branch, paint);
          }
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant _SnowPainter oldDelegate) =>
      color != oldDelegate.color;
}
