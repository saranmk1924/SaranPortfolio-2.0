import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/rendering.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/widgets/motion_preferences.dart';

/// One shared, visibility-gated clock; badges never cover the portrait or links.
class TechnologyOrbit extends StatefulWidget {
  const TechnologyOrbit({super.key, required this.child});
  final Widget child;

  @override
  State<TechnologyOrbit> createState() => _TechnologyOrbitState();
}

class _TechnologyOrbitState extends State<TechnologyOrbit>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late final AnimationController _motion =
      AnimationController(
        vsync: this,
        duration: const Duration(milliseconds: 3200),
      )..addStatusListener((status) {
        if (status == AnimationStatus.completed) _schedule();
      });
  Timer? _pause;
  ScrollPosition? _scroll;
  bool _foreground = true;
  bool _checking = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _scroll?.removeListener(_check);
    _scroll = Scrollable.maybeOf(context)?.position;
    _scroll?.addListener(_check);
    _check();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _foreground = state == AppLifecycleState.resumed;
    _check();
  }

  void _schedule() {
    _pause?.cancel();
    _pause = Timer(const Duration(milliseconds: 500), () {
      _pause = null;
      _check();
    });
  }

  void _check() {
    if (_checking || !mounted) return;
    _checking = true;
    WidgetsBinding.instance.ensureVisualUpdate();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checking = false;
      if (!mounted) return;
      final box = context.findRenderObject();
      final viewport = box == null ? null : RenderAbstractViewport.maybeOf(box);
      var visible = false;
      if (box is RenderBox && box.hasSize && viewport != null) {
        final bounds = MatrixUtils.transformRect(
          box.getTransformTo(viewport),
          Offset.zero & box.size,
        );
        visible = bounds.overlaps(viewport.paintBounds);
      }
      final active =
          visible &&
          _foreground &&
          TickerMode.valuesOf(context).enabled &&
          !prefersReducedMotion(context);
      if (!active) {
        _pause?.cancel();
        _pause = null;
        _motion.stop();
      } else if (!_motion.isAnimating && _pause == null) {
        _motion.forward(from: _motion.isCompleted ? 0 : _motion.value);
      }
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _scroll?.removeListener(_check);
    _pause?.cancel();
    _motion.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      _TechnologyMotion(motion: _motion, child: widget.child);
}

class _TechnologyMotion extends InheritedWidget {
  const _TechnologyMotion({required this.motion, required super.child});
  final Animation<double> motion;
  @override
  bool updateShouldNotify(_TechnologyMotion oldWidget) =>
      motion != oldWidget.motion;
}

/// Eight decorative marks stay attached to the portrait perimeter only.
class PortraitTechnologyRing extends StatelessWidget {
  const PortraitTechnologyRing({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final desktop = MediaQuery.sizeOf(context).width >= 1100;
    final size = desktop ? 40.0 : 30.0;
    final inset = desktop ? 32.0 : 24.0;
    final outward = desktop ? 12.0 : 8.0;
    return TechnologyOrbit(
      child: Padding(
        padding: EdgeInsets.all(inset),
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            child,
            Positioned.fill(
              child: LayoutBuilder(
                builder: (context, bounds) {
                  final w = bounds.maxWidth;
                  final h = bounds.maxHeight;
                  final points = [
                    Offset(-outward, h * .25),
                    Offset(w * .25, -outward),
                    Offset(w * .75, -outward),
                    Offset(w + outward, h * .25),
                    Offset(w + outward, h * .75),
                    Offset(w * .75, h + outward),
                    Offset(-outward, h * .75),
                    Offset(w * .25, h + outward),
                  ];
                  return Stack(
                    clipBehavior: Clip.none,
                    children: [
                      for (final (index, point) in points.indexed)
                        Positioned(
                          left: point.dx - size / 2,
                          top: point.dy - size / 2,
                          child: _FloatingLogo(index: index, size: size),
                        ),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FloatingLogo extends StatefulWidget {
  const _FloatingLogo({required this.index, required this.size});
  final int index;
  final double size;
  @override
  State<_FloatingLogo> createState() => _FloatingLogoState();
}

class _FloatingLogoState extends State<_FloatingLogo> {
  Offset _escape = Offset.zero;
  @override
  Widget build(BuildContext context) {
    final motion = context
        .dependOnInheritedWidgetOfExactType<_TechnologyMotion>()!
        .motion;
    final reduced = prefersReducedMotion(context);
    final colors = Theme.of(context).colorScheme;
    final primary = colors.primary;
    final asset = switch (widget.index) {
      0 => 'flutter',
      1 => 'firebase',
      5 => 'cloudflare',
      6 => 'java',
      _ => null,
    };
    final artwork = ExcludeSemantics(
      child: RepaintBoundary(
        child: Container(
          padding: EdgeInsets.all(widget.size * 0.16),
          decoration: BoxDecoration(
            color: colors.surfaceContainerHigh,
            borderRadius: BorderRadius.circular(widget.size * 0.28),
            border: Border.all(color: colors.primary.withValues(alpha: 0.65)),
            boxShadow: const [
              BoxShadow(
                color: Color(0x26000000),
                blurRadius: 6,
                offset: Offset(0, 2),
              ),
            ],
          ),
          child: SizedBox.square(
            dimension: widget.size * 0.68,
            child: asset != null
                ? Image.asset(
                    'assets/technology/$asset.png',
                    fit: BoxFit.contain,
                  )
                : Icon(
                    switch (widget.index) {
                      2 => Icons.auto_awesome_outlined,
                      3 => Icons.account_tree_outlined,
                      7 => Icons.merge_type,
                      _ => Icons.manage_search_outlined,
                    },
                    size: widget.size * 0.68,
                    color: primary,
                  ),
          ),
        ),
      ),
    );
    return MouseRegion(
      onEnter: reduced
          ? null
          : (event) => setState(() {
              _escape = Offset(
                event.localPosition.dx < widget.size / 2 ? 5 : -5,
                -5,
              );
            }),
      onExit: (_) => setState(() => _escape = Offset.zero),
      child: TweenAnimationBuilder<Offset>(
        tween: Tween(end: reduced ? Offset.zero : _escape),
        duration: reduced ? Duration.zero : const Duration(milliseconds: 240),
        child: AnimatedBuilder(
          animation: motion,
          child: artwork,
          builder: (_, child) => Transform.translate(
            offset: Offset(
              0,
              reduced
                  ? 0
                  : 2 *
                        math.sin(
                          motion.value * math.pi * 2 + widget.index * 1.7,
                        ),
            ),
            transformHitTests: false,
            child: child,
          ),
        ),
        builder: (_, escape, child) => Transform.translate(
          offset: escape,
          transformHitTests: false,
          child: child,
        ),
      ),
    );
  }
}
