import 'dart:math' as math;

import 'package:flutter/material.dart';

/// The SUTAR mark: the sawn log end from the app icon, drawn in code.
///
/// The launcher icon is a single cut log end seen face on: a dark bark rim, a
/// pale disc of end grain with a warm hairline just inside the rim, growth
/// rings, and a brass centre. This draws the same mark from the same geometry
/// and the same colours, so the header and the icon never drift apart.
///
/// At 27 px the icon's five fine rings blur into a smudge, so this uses the
/// icon's simplified small variant: two thicker rings and a slightly larger
/// brass centre, which is what the mdpi and hdpi launcher icons use.
class LogMark extends StatelessWidget {
  const LogMark({
    super.key,
    this.size = 24,
    this.bark = const Color(0xFF4A2C1A),
    this.endGrain = const Color(0xFFF7EFE0),
    this.ring = const Color(0xFF966C48),
    this.pith = const Color(0xFFC08A38),
  });

  /// Side of the square the mark is drawn in.
  final double size;

  /// The dark bark rim.
  final Color bark;

  /// The pale sawn face inside the rim.
  final Color endGrain;

  /// The growth rings.
  final Color ring;

  /// The brass centre.
  final Color pith;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter:
            _LogPainter(bark: bark, endGrain: endGrain, ring: ring, pith: pith),
      ),
    );
  }
}

class _LogPainter extends CustomPainter {
  _LogPainter({
    required this.bark,
    required this.endGrain,
    required this.ring,
    required this.pith,
  });

  final Color bark;
  final Color endGrain;
  final Color ring;
  final Color pith;

  /// Growth rings as a fraction of the sawn face's radius, and their width as
  /// a fraction of that radius. The icon's simplified small variant.
  static const List<List<double>> _rings = <List<double>>[
    <double>[0.62, 0.105],
    <double>[0.34, 0.100],
  ];

  /// The brass centre, as a fraction of the sawn face's radius.
  static const double _pith = 0.145;

  @override
  void paint(Canvas canvas, Size size) {
    // The icon's design space: outer radius 0.985 of the art square, bark rim
    // 0.157 of that, leaving the sawn face inside.
    final double r = size.width / 2 * 0.985;
    final double rim = r * 0.157;
    final double inner = r - rim;
    final Offset centre = Offset(size.width / 2, size.height / 2);

    // Bark rim.
    canvas.drawCircle(centre, r, Paint()..color = bark);
    // Sawn face.
    canvas.drawCircle(centre, inner, Paint()..color = endGrain);
    // Warm hairline just inside the rim, where the bark meets the wood.
    canvas.drawCircle(
      centre,
      inner - r * 0.012,
      Paint()
        ..color = ring
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(0.6, r * 0.018),
    );

    // Growth rings.
    for (final List<double> spec in _rings) {
      final Paint paint = Paint()
        ..color = ring
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(0.7, inner * spec[1]);
      canvas.drawCircle(centre, inner * spec[0], paint);
    }

    // Brass centre.
    canvas.drawCircle(centre, inner * _pith, Paint()..color = pith);
  }

  @override
  bool shouldRepaint(covariant _LogPainter old) =>
      old.bark != bark ||
      old.endGrain != endGrain ||
      old.ring != ring ||
      old.pith != pith;
}
