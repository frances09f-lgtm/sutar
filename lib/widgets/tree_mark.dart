import 'package:flutter/material.dart';

enum TreeStyle { branch, canopy, rings }

/// The SUTAR mark: a tree drawn with a few strokes, so it reads at 24 px in
/// the header and at 512 px as the app icon.
class TreeMark extends StatelessWidget {
  const TreeMark({
    super.key,
    this.size = 24,
    this.color = Colors.white,
    this.style = TreeStyle.branch,
    this.strokeWidth = 1.7,
  });

  final double size;
  final Color color;
  final TreeStyle style;
  final double strokeWidth;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _TreePainter(
          color: color,
          style: style,
          strokeWidth: strokeWidth,
        ),
      ),
    );
  }
}

class _TreePainter extends CustomPainter {
  _TreePainter(
      {required this.color, required this.style, required this.strokeWidth});

  final Color color;
  final TreeStyle style;
  final double strokeWidth;

  Offset _p(Size s, double x, double y) => Offset(x * s.width, y * s.height);

  @override
  void paint(Canvas canvas, Size size) {
    final double w = size.width;
    final Paint stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth * (w / 24)
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final Paint fill = Paint()..color = color;

    switch (style) {
      case TreeStyle.branch:
        // trunk
        canvas.drawLine(_p(size, 0.5, 0.93), _p(size, 0.5, 0.22), stroke);
        // three pairs of branches
        final List<double> ys = <double>[0.74, 0.58, 0.42];
        for (int i = 0; i < ys.length; i++) {
          final double y = ys[i];
          final double spread = 0.26 - i * 0.03;
          final Path left = Path()
            ..moveTo(_p(size, 0.5, y).dx, _p(size, 0.5, y).dy)
            ..quadraticBezierTo(
              _p(size, 0.5 - spread * 0.55, y - 0.02).dx,
              _p(size, 0.5 - spread * 0.55, y - 0.02).dy,
              _p(size, 0.5 - spread, y - 0.16).dx,
              _p(size, 0.5 - spread, y - 0.16).dy,
            );
          final Path right = Path()
            ..moveTo(_p(size, 0.5, y).dx, _p(size, 0.5, y).dy)
            ..quadraticBezierTo(
              _p(size, 0.5 + spread * 0.55, y - 0.02).dx,
              _p(size, 0.5 + spread * 0.55, y - 0.02).dy,
              _p(size, 0.5 + spread, y - 0.16).dx,
              _p(size, 0.5 + spread, y - 0.16).dy,
            );
          canvas.drawPath(left, stroke);
          canvas.drawPath(right, stroke);
          canvas.drawCircle(_p(size, 0.5 - spread, y - 0.16), w * 0.035, fill);
          canvas.drawCircle(_p(size, 0.5 + spread, y - 0.16), w * 0.035, fill);
        }
        canvas.drawCircle(_p(size, 0.5, 0.19), w * 0.045, fill);
      case TreeStyle.canopy:
        canvas.drawLine(_p(size, 0.5, 0.93), _p(size, 0.5, 0.46), stroke);
        canvas.drawCircle(_p(size, 0.5, 0.30), w * 0.17, fill);
        canvas.drawCircle(_p(size, 0.33, 0.42), w * 0.12, fill);
        canvas.drawCircle(_p(size, 0.67, 0.42), w * 0.12, fill);
        canvas.drawLine(_p(size, 0.30, 0.93), _p(size, 0.70, 0.93), stroke);
      case TreeStyle.rings:
        // tree inside a badge ring
        canvas.drawCircle(_p(size, 0.5, 0.5), w * 0.44, stroke);
        canvas.drawLine(_p(size, 0.5, 0.78), _p(size, 0.5, 0.34), stroke);
        for (final double y in <double>[0.64, 0.52]) {
          final double spread = 0.15;
          final Path l = Path()
            ..moveTo(_p(size, 0.5, y).dx, _p(size, 0.5, y).dy)
            ..quadraticBezierTo(
              _p(size, 0.5 - spread * 0.6, y - 0.01).dx,
              _p(size, 0.5 - spread * 0.6, y - 0.01).dy,
              _p(size, 0.5 - spread, y - 0.10).dx,
              _p(size, 0.5 - spread, y - 0.10).dy,
            );
          final Path r = Path()
            ..moveTo(_p(size, 0.5, y).dx, _p(size, 0.5, y).dy)
            ..quadraticBezierTo(
              _p(size, 0.5 + spread * 0.6, y - 0.01).dx,
              _p(size, 0.5 + spread * 0.6, y - 0.01).dy,
              _p(size, 0.5 + spread, y - 0.10).dx,
              _p(size, 0.5 + spread, y - 0.10).dy,
            );
          canvas.drawPath(l, stroke);
          canvas.drawPath(r, stroke);
        }
        canvas.drawCircle(_p(size, 0.5, 0.30), w * 0.045, fill);
    }
  }

  @override
  bool shouldRepaint(covariant _TreePainter old) =>
      old.color != color ||
      old.style != style ||
      old.strokeWidth != strokeWidth;
}
