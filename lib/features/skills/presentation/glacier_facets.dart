import 'package:material_ui/material_ui.dart';

/// Static ice facets keep the texture vector-only and outside the reading area.
class GlacierFacets extends CustomPainter {
  const GlacierFacets({required this.color, required this.variant});
  final Color color;
  final int variant;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.clipRRect(
      RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(14)),
    );
    final w = size.width;
    final h = size.height;
    final shift = (variant % 3) * .035;
    final ridge = Offset(w * (.79 + shift), h * .13);
    final paint = Paint()..color = color.withValues(alpha: .10);
    canvas.drawPath(
      Path()
        ..moveTo(w * .61, h)
        ..lineTo(ridge.dx, ridge.dy)
        ..lineTo(w * .93, h)
        ..close(),
      paint,
    );
    paint.color = color.withValues(alpha: .17);
    canvas.drawPath(
      Path()
        ..moveTo(ridge.dx, ridge.dy)
        ..lineTo(w, h * .62)
        ..lineTo(w, h)
        ..lineTo(w * .93, h)
        ..close(),
      paint,
    );
    paint.color = color.withValues(alpha: .07);
    canvas.drawPath(
      Path()
        ..moveTo(w * .80, h)
        ..lineTo(w, h * .24)
        ..lineTo(w, h)
        ..close(),
      paint,
    );
    paint
      ..color = color.withValues(alpha: .24)
      ..style = PaintingStyle.stroke
      ..strokeWidth = .8;
    canvas.drawPath(
      Path()
        ..moveTo(w * .61, h)
        ..lineTo(ridge.dx, ridge.dy)
        ..lineTo(w, h * .62),
      paint,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(GlacierFacets oldDelegate) =>
      color != oldDelegate.color || variant != oldDelegate.variant;
}
