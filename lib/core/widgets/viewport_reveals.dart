import 'motion_preferences.dart';

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

/// Checks pending reveals after layout, at most once per scrolling frame.
class ViewportReveals extends StatefulWidget {
  const ViewportReveals({super.key, required this.child});

  final Widget child;

  @override
  State<ViewportReveals> createState() => _ViewportRevealsState();
}

class _ViewportRevealsState extends State<ViewportReveals> {
  final _pending = <_RevealOnEntryState>{};
  bool _scheduled = false;
  int _entrances = 0;

  void _scheduleCheck() {
    if (_pending.isEmpty || _scheduled) return;
    _scheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _scheduled = false;
      if (!mounted) return;
      _pending.removeWhere((reveal) => reveal._revealIfVisible());
    });
  }

  @override
  Widget build(BuildContext context) => _RevealScope(
    owner: this,
    child: NotificationListener<ScrollMetricsNotification>(
      onNotification: (notification) {
        if (notification.depth == 0) _scheduleCheck();
        return false;
      },
      child: NotificationListener<ScrollNotification>(
        onNotification: (notification) {
          if (notification.depth == 0) _scheduleCheck();
          return false;
        },
        child: widget.child,
      ),
    ),
  );
}

class _RevealScope extends InheritedWidget {
  const _RevealScope({required this.owner, required super.child});

  final _ViewportRevealsState owner;

  @override
  bool updateShouldNotify(_RevealScope oldWidget) => owner != oldWidget.owner;
}

/// An alternating horizontal, one-shot entrance. Content stays readable and interactive even
/// before the viewport reaches it. Motion does not affect layout.
class RevealOnEntry extends StatefulWidget {
  const RevealOnEntry({
    super.key,
    required this.child,
    this.delay = Duration.zero,
    this.fade = true,
    this.fromRight,
  });

  final Widget child;
  final Duration delay;
  final bool fade;
  final bool? fromRight;

  @override
  State<RevealOnEntry> createState() => _RevealOnEntryState();
}

class _RevealOnEntryState extends State<RevealOnEntry> {
  static const _distance = 56.0;
  static const _travel = Duration(milliseconds: 850);

  _ViewportRevealsState? _owner;
  bool _started = false;
  double? _direction;
  bool _finished = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final owner = context
        .dependOnInheritedWidgetOfExactType<_RevealScope>()
        ?.owner;
    final reduceMotion = prefersReducedMotion(context);
    _owner?._pending.remove(this);
    _owner = owner;
    _direction ??=
        (widget.fromRight ?? ((owner == null ? 0 : owner._entrances++).isOdd))
        ? 1
        : -1;

    if (reduceMotion || owner == null) _finished = true;
    if (!_started && !_finished && owner != null) {
      owner._pending.add(this);
      owner._scheduleCheck();
    }
  }

  bool _revealIfVisible() {
    if (!mounted || _started || _finished) return true;
    final box = context.findRenderObject();
    if (box is! RenderBox || !box.hasSize || !box.attached) return false;
    final viewport = RenderAbstractViewport.maybeOf(box);
    if (viewport == null || !viewport.attached) return false;

    final bounds = MatrixUtils.transformRect(
      box.getTransformTo(viewport),
      Offset.zero & box.size,
    );
    final visible = viewport.paintBounds;
    final overlap = bounds.intersect(visible).height;
    // Start a few pixels inside the clip, not when an edge merely touches it.
    if (overlap < 16) return false;
    setState(() => _started = true);
    return true;
  }

  @override
  void dispose() {
    _owner?._pending.remove(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_finished) return widget.child;
    final content = RepaintBoundary(child: widget.child);
    if (!_started) {
      return Transform.translate(
        offset: Offset((_direction ?? -1) * _distance, 0),
        child: widget.fade ? Opacity(opacity: 0.18, child: content) : content,
      );
    }

    final duration = _travel + widget.delay;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: _distance, end: 0),
      duration: duration,
      curve: Interval(
        widget.delay.inMicroseconds / duration.inMicroseconds,
        1,
        curve: Curves.easeOutCubic,
      ),
      onEnd: () => setState(() => _finished = true),
      child: content,
      builder: (context, dy, child) => Transform.translate(
        offset: Offset((_direction ?? -1) * dy, 0),
        child: widget.fade
            ? Opacity(opacity: 1 - 0.82 * dy / _distance, child: child)
            : child,
      ),
    );
  }
}
