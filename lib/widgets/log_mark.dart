import 'dart:math' as math;

import 'package:flutter/material.dart';

/// The SUTAR mark: the pile of log ends from the app icon, drawn in code.
///
/// The header used to carry a single tree while the launcher icon was a pile of
/// logs, so the two never matched. This draws the icon's own pile, in the same
/// geometry, so the header mark and the app icon are the same mark.
///
/// The logs are painted in [color] and separated by rings painted in the
/// gradient of the tile behind them ([backgroundColors] over
/// [backgroundSize]), so the gaps read as that tile showing through. Without
/// them, three overlapping discs merge into one blob at 27 px.
class LogMark extends StatelessWidget {
  const LogMark({
    super.key,
    this.size = 24,
    this.color = Colors.white,
    required this.backgroundColors,
    required this.backgroundSize,
    this.gap = 0.30,
  });

  /// Side of the square the mark is drawn in.
  final double size;

  /// Colour the logs are painted in.
  final Color color;

  /// The gradient of the tile behind the mark, top-left to bottom-right.
  final List<Color> backgroundColors;

  /// Side of that tile, so the separators line up with its gradient exactly.
  final double backgroundSize;

  /// Gap between two logs, as a fraction of a log's radius.
  final double gap;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _LogPainter(
          color: color,
          backgroundColors: backgroundColors,
          backgroundSize: backgroundSize,
          gap: gap,
        ),
      ),
    );
  }
}

class _LogPainter extends CustomPainter {
  _LogPainter({
    required this.color,
    required this.backgroundColors,
    required this.backgroundSize,
    required this.gap,
  });

  final Color color;
  final List<Color> backgroundColors;
  final double backgroundSize;
  final double gap;

  /// The pile in the app icon's 1024 design space: centre x, centre y, radius.
  /// Same numbers as the icon, so the two marks stay the same shape.
  static const List<List<double>> _logs = <List<double>>[
    <double>[358, 618, 196],
    <double>[666, 618, 196],
    <double>[512, 384, 188],
  ];

  /// The pile's bounding box in that same space, used to centre and fit it.
  static const double _left = 162;
  static const double _top = 196;
  static const double _right = 862;
  static const double _bottom = 814;

  @override
  void paint(Canvas canvas, Size size) {
    final double k = size.width * 0.96 / (_right - _left);
    final double midX = (_left + _right) / 2;
    final double midY = (_top + _bottom) / 2;

    // The tile's gradient, mapped into this painter's coordinates.
    final double inset = (backgroundSize - size.width) / 2;
    final Rect background =
        Rect.fromLTWH(-inset, -inset, backgroundSize, backgroundSize);
    final Paint separator = Paint()
      ..style = PaintingStyle.stroke
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: backgroundColors,
      ).createShader(background);
    final Paint log = Paint()..color = color;

    for (final List<double> spec in _logs) {
      final Offset centre = Offset(
        (spec[0] - midX) * k + size.width / 2,
        (spec[1] - midY) * k + size.height / 2,
      );
      final double radius = spec[2] * k;
      canvas.drawCircle(centre, radius, log);
      // Half of this stroke falls outside the disc, where it matches the tile
      // and disappears; the half inside the next log drawn is the gap.
      separator.strokeWidth = math.max(1.0, radius * gap);
      canvas.drawCircle(centre, radius, separator);
    }
  }

  @override
  bool shouldRepaint(covariant _LogPainter old) =>
      old.color != color ||
      old.gap != gap ||
      old.backgroundSize != backgroundSize ||
      old.backgroundColors != backgroundColors;
}
