import 'package:flutter/widgets.dart';

enum Glyph { upDown, check, minus, search, clear, right, back, handle }

/// Small marks used inside the widgets, drawn without an icon font.
class GlyphIcon extends StatelessWidget {
  const GlyphIcon(this.glyph, {super.key, required this.color, required this.size});

  final Glyph glyph;
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) => CustomPaint(size: Size.square(size), painter: _GlyphPainter(glyph, color));
}

class _GlyphPainter extends CustomPainter {
  const _GlyphPainter(this.glyph, this.color);

  final Glyph glyph;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width;
    Offset p(double x, double y) => Offset(x * s, y * s);
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = s * 0.13
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..color = color;
    switch (glyph) {
      case Glyph.upDown:
        canvas.drawPath(Path()..addPolygon([p(.25, .36), p(.5, .12), p(.75, .36)], false), stroke);
        canvas.drawPath(Path()..addPolygon([p(.25, .64), p(.5, .88), p(.75, .64)], false), stroke);
      case Glyph.check:
        canvas.drawPath(Path()..addPolygon([p(.14, .54), p(.4, .8), p(.86, .22)], false), stroke);
      case Glyph.minus:
        canvas.drawLine(p(.18, .5), p(.82, .5), stroke);
      case Glyph.search:
        canvas.drawCircle(p(.42, .42), s * .3, stroke);
        canvas.drawLine(p(.65, .65), p(.9, .9), stroke);
      case Glyph.right:
        canvas.drawPath(Path()..addPolygon([p(.36, .2), p(.66, .5), p(.36, .8)], false), stroke);
      case Glyph.back:
        canvas.drawPath(Path()..addPolygon([p(.62, .14), p(.28, .5), p(.62, .86)], false), stroke);
      case Glyph.handle:
        for (final y in [.3, .5, .7]) {
          canvas.drawLine(p(.18, y), p(.82, y), stroke);
        }
      case Glyph.clear:
        canvas.drawLine(p(.22, .22), p(.78, .78), stroke);
        canvas.drawLine(p(.78, .22), p(.22, .78), stroke);
    }
  }

  @override
  bool shouldRepaint(_GlyphPainter oldDelegate) => glyph != oldDelegate.glyph || color != oldDelegate.color;
}
