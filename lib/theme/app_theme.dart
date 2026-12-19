import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'app_palette.dart';

export 'app_palette.dart';

/// Type scale. Colours are left out on purpose: text inherits the colour from
/// the active theme, so the same style works in light and dark.
class AppText {
  AppText._();

  static const List<String> fallback = <String>['NotoSansDevanagari'];

  static const TextStyle display = TextStyle(
    fontFamily: 'Inter',
    fontFamilyFallback: fallback,
    fontSize: 34,
    height: 1.1,
    fontWeight: FontWeight.w800,
    letterSpacing: -1.1,
  );

  static const TextStyle displaySmall = TextStyle(
    fontFamily: 'Inter',
    fontFamilyFallback: fallback,
    fontSize: 26,
    height: 1.15,
    fontWeight: FontWeight.w800,
    letterSpacing: -0.7,
  );

  static const TextStyle screenTitle = TextStyle(
    fontFamily: 'Inter',
    fontFamilyFallback: fallback,
    fontSize: 22,
    height: 1.2,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.4,
  );

  static const TextStyle cardTitle = TextStyle(
    fontFamily: 'Inter',
    fontFamilyFallback: fallback,
    fontSize: 16,
    height: 1.3,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.2,
  );

  static const TextStyle bodyStrong = TextStyle(
    fontFamily: 'Inter',
    fontFamilyFallback: fallback,
    fontSize: 14,
    height: 1.4,
    fontWeight: FontWeight.w600,
  );

  static const TextStyle body = TextStyle(
    fontFamily: 'Inter',
    fontFamilyFallback: fallback,
    fontSize: 14,
    height: 1.4,
    fontWeight: FontWeight.w500,
  );

  static const TextStyle caption = TextStyle(
    fontFamily: 'Inter',
    fontFamilyFallback: fallback,
    fontSize: 12,
    height: 1.35,
    fontWeight: FontWeight.w500,
  );

  static const TextStyle chip = TextStyle(
    fontFamily: 'Inter',
    fontFamilyFallback: fallback,
    fontSize: 11,
    height: 1.1,
    fontWeight: FontWeight.w700,
    letterSpacing: 0.3,
  );

  static const TextStyle money = TextStyle(
    fontFamily: 'Inter',
    fontFamilyFallback: fallback,
    fontSize: 17,
    height: 1.2,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.3,
  );

  static const TextStyle button = TextStyle(
    fontFamily: 'Inter',
    fontFamilyFallback: fallback,
    fontSize: 15,
    height: 1.2,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.1,
  );

  static TextStyle moneyLarge(Color color) => TextStyle(
        fontFamily: 'Inter',
        fontFamilyFallback: fallback,
        fontSize: 32,
        height: 1.1,
        fontWeight: FontWeight.w800,
        letterSpacing: -1.0,
        color: color,
      );
}

class AppTheme {
  AppTheme._();

  static ThemeData light() => _build(AppPalette.light, Brightness.light);

  static ThemeData dark() => _build(AppPalette.dark, Brightness.dark);

  static ThemeData _build(AppPalette p, Brightness brightness) {
    final ThemeData base = ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: ColorScheme.fromSeed(
        seedColor: p.blue,
        brightness: brightness,
        primary: p.blue,
        surface: p.surface,
        error: p.red,
      ),
      scaffoldBackgroundColor: p.background,
      fontFamily: 'Inter',
    );

    return base.copyWith(
      textTheme: base.textTheme
          .apply(
            fontFamily: 'Inter',
            bodyColor: p.textPrimary,
            displayColor: p.textPrimary,
          )
          .copyWith(
            bodyMedium:
                base.textTheme.bodyMedium?.copyWith(color: p.textPrimary),
          ),
      appBarTheme: AppBarTheme(
        backgroundColor: p.background,
        surfaceTintColor: p.background,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        foregroundColor: p.textPrimary,
        titleTextStyle: AppText.cardTitle.copyWith(color: p.textPrimary),
        systemOverlayStyle: SystemUiOverlayStyle(
          statusBarColor: Colors.transparent,
          statusBarIconBrightness: brightness == Brightness.dark
              ? Brightness.light
              : Brightness.dark,
          statusBarBrightness: brightness,
        ),
      ),
      dividerTheme: DividerThemeData(color: p.divider, thickness: 1, space: 1),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: p.isDark ? p.surfaceMuted : p.heroEnd,
        contentTextStyle: AppText.body.copyWith(
          color: p.onColor(p.isDark ? p.surfaceMuted : p.heroEnd),
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        insetPadding: const EdgeInsets.all(16),
      ),
      datePickerTheme: DatePickerThemeData(
        backgroundColor: p.surface,
        headerBackgroundColor: p.blue,
        headerForegroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      ),
      textSelectionTheme: TextSelectionThemeData(
        cursorColor: p.blue,
        selectionColor: p.blue.withValues(alpha: 0.25),
        selectionHandleColor: p.blue,
      ),
      extensions: <ThemeExtension<dynamic>>[p],
    );
  }
}
