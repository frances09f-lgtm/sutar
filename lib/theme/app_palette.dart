import 'package:flutter/material.dart';

/// Every colour the app paints with, in one place, with a light and a dark
/// set. Widgets read it with `context.palette` so a theme switch repaints
/// everything at once.
@immutable
class AppPalette extends ThemeExtension<AppPalette> {
  const AppPalette({
    required this.background,
    required this.surface,
    required this.surfaceMuted,
    required this.border,
    required this.divider,
    required this.textPrimary,
    required this.textSecondary,
    required this.textTertiary,
    required this.blue,
    required this.blueDark,
    required this.blueTint,
    required this.red,
    required this.redTint,
    required this.green,
    required this.greenTint,
    required this.amber,
    required this.amberTint,
    required this.heroStart,
    required this.heroEnd,
    required this.heroShadow,
    required this.shadow,
    required this.isDark,
  });

  final Color background;
  final Color surface;
  final Color surfaceMuted;
  final Color border;
  final Color divider;
  final Color textPrimary;
  final Color textSecondary;
  final Color textTertiary;
  final Color blue;
  final Color blueDark;
  final Color blueTint;
  final Color red;
  final Color redTint;
  final Color green;
  final Color greenTint;
  final Color amber;
  final Color amberTint;
  final Color heroStart;
  final Color heroEnd;
  final Color heroShadow;
  final Color shadow;
  final bool isDark;

  static const AppPalette light = AppPalette(
    background: Color(0xFFFFFDFB),
    surface: Color(0xFFFFFFFF),
    surfaceMuted: Color(0xFFF8F1E9),
    border: Color(0xFFEADFD2),
    divider: Color(0xFFF1E7DC),
    textPrimary: Color(0xFF231A12),
    textSecondary: Color(0xFF6F6257),
    textTertiary: Color(0xFFA2907E),
    blue: Color(0xFF7A4A22),
    blueDark: Color(0xFF5A3416),
    blueTint: Color(0xFFF6EADF),
    red: Color(0xFFC0392B),
    redTint: Color(0xFFFBEDEA),
    green: Color(0xFF0B7A4B),
    greenTint: Color(0xFFE9F7EF),
    amber: Color(0xFFB5761F),
    amberTint: Color(0xFFFDF4E3),
    heroStart: Color(0xFF4A2E1A),
    heroEnd: Color(0xFF2E1B0E),
    heroShadow: Color(0x332E1B0E),
    shadow: Color(0x0F3B2A1C),
    isDark: false,
  );

  static const AppPalette dark = AppPalette(
    background: Color(0xFF14100C),
    surface: Color(0xFF1E1813),
    surfaceMuted: Color(0xFF2A211A),
    border: Color(0xFF3D2F24),
    divider: Color(0xFF2F251C),
    textPrimary: Color(0xFFF7F0E8),
    textSecondary: Color(0xFFBFAF9E),
    textTertiary: Color(0xFF8E7C69),
    blue: Color(0xFFD9A46B),
    blueDark: Color(0xFFB97F45),
    blueTint: Color(0xFF35271B),
    red: Color(0xFFFF8A7A),
    redTint: Color(0xFF3B211C),
    green: Color(0xFF56D6A0),
    greenTint: Color(0xFF12332A),
    amber: Color(0xFFF0BE79),
    amberTint: Color(0xFF3A2C17),
    heroStart: Color(0xFF432C1B),
    heroEnd: Color(0xFF2A1B10),
    heroShadow: Color(0x66000000),
    shadow: Color(0x40000000),
    isDark: true,
  );

  /// Text/icon colour that stays readable on top of [background].
  Color onColor(Color background) {
    final double l = background.computeLuminance();
    return l > 0.55 ? const Color(0xFF1E1409) : Colors.white;
  }

  List<BoxShadow> get cardShadow => <BoxShadow>[
        BoxShadow(color: shadow, blurRadius: 18, offset: const Offset(0, 6)),
      ];

  static AppPalette of(BuildContext context) {
    return Theme.of(context).extension<AppPalette>() ?? light;
  }

  @override
  AppPalette copyWith({bool? isDark}) => this;

  @override
  AppPalette lerp(ThemeExtension<AppPalette>? other, double t) {
    if (other is! AppPalette) return this;
    return t < 0.5 ? this : other;
  }
}

extension AppPaletteContext on BuildContext {
  AppPalette get palette => AppPalette.of(this);
}
