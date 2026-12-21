import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import 'press_scale.dart';

class PrimaryButton extends StatelessWidget {
  const PrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.color,
    this.height = 56,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final Color? color;
  final double height;

  @override
  Widget build(BuildContext context) {
    final AppPalette c = context.palette;
    final bool enabled = onPressed != null;
    final Color base = color ?? c.blue;
    return SizedBox(
      height: height,
      width: double.infinity,
      child: Material(
        color: enabled ? base : base.withValues(alpha: 0.45),
        borderRadius: BorderRadius.circular(16),
        child: PressScale(
            child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onPressed,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: <Widget>[
                if (icon != null) ...<Widget>[
                  Icon(icon, size: 20, color: c.onColor(base)),
                  const SizedBox(width: 8),
                ],
                Text(label,
                    style: AppText.button.copyWith(color: c.onColor(base))),
              ],
            ),
          ),
        )),
      ),
    );
  }
}

class GhostButton extends StatelessWidget {
  const GhostButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.height = 52,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final double height;

  @override
  Widget build(BuildContext context) {
    final AppPalette c = context.palette;
    return SizedBox(
      height: height,
      width: double.infinity,
      child: Material(
        color: c.surfaceMuted,
        borderRadius: BorderRadius.circular(16),
        child: PressScale(
            child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onPressed,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: <Widget>[
              if (icon != null) ...<Widget>[
                Icon(icon, size: 19, color: c.textPrimary),
                const SizedBox(width: 8),
              ],
              Text(
                label,
                style: AppText.button.copyWith(color: c.textPrimary),
              ),
            ],
          ),
        )),
      ),
    );
  }
}
