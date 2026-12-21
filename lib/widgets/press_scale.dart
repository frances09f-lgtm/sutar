import 'package:flutter/material.dart';

/// Press feedback for anything tappable: a short 0.98 scale while the finger
/// is down, on top of whatever ink ripple the child already draws.
///
/// It listens to raw pointer events instead of adding a gesture recogniser, so
/// it never competes with the child's own tap handling (a nested
/// [GestureDetector] would lose the arena to the child's [InkWell] and never
/// fire). One implementation for every row, card, list item and button in the
/// app, so the press feels the same everywhere.
class PressScale extends StatefulWidget {
  const PressScale({
    super.key,
    required this.child,
    this.scale = 0.98,
    this.duration = const Duration(milliseconds: 120),
  });

  final Widget child;

  /// How far the surface shrinks while pressed. Kept small on purpose.
  final double scale;

  /// How long the shrink and the release take. No bounce.
  final Duration duration;

  @override
  State<PressScale> createState() => _PressScaleState();
}

class _PressScaleState extends State<PressScale> {
  bool _pressed = false;

  void _set(bool value) {
    if (_pressed == value) return;
    setState(() => _pressed = value);
  }

  @override
  Widget build(BuildContext context) {
    return Listener(
      onPointerDown: (_) => _set(true),
      onPointerUp: (_) => _set(false),
      onPointerCancel: (_) => _set(false),
      child: AnimatedScale(
        scale: _pressed ? widget.scale : 1.0,
        duration: widget.duration,
        curve: Curves.easeOut,
        child: widget.child,
      ),
    );
  }
}
