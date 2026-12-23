import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Typography copied from the Wizzo mobile app
/// (`wizzo/mobile/lib/core/theme/app_theme.dart`).
///
/// Inter for the large display sizes and Poppins for headings, titles, body
/// and labels, with Wizzo's `headlineSmall` (20) and `titleLarge` (18)
/// overrides. Every text size is reduced by 3px across the app.
abstract final class AppTypography {
  /// Reduces a size by 3px, floored so text never disappears.
  static double reduced(double size) {
    final double next = size - 3;
    return next < 7 ? 7 : next;
  }

  static TextTheme textTheme(
    Color color, {
    Brightness brightness = Brightness.light,
  }) {
    final TextTheme base = ThemeData(brightness: brightness).textTheme;
    final TextTheme body = GoogleFonts.interTextTheme(
      base,
    ).apply(bodyColor: color, displayColor: color);
    final TextTheme display = GoogleFonts.poppinsTextTheme(body);

    return _shrink(
      display.copyWith(
        displayLarge: body.displayLarge,
        displayMedium: body.displayMedium,
        displaySmall: body.displaySmall,
        headlineLarge: display.headlineLarge,
        headlineMedium: display.headlineMedium,
        headlineSmall: display.headlineSmall?.copyWith(
          fontSize: reduced(20),
        ),
        titleLarge: display.titleLarge?.copyWith(fontSize: reduced(18)),
        titleMedium: display.titleMedium,
        titleSmall: display.titleSmall,
      ),
    );
  }

  static TextTheme _shrink(TextTheme t) => t.copyWith(
    displayLarge: _shrinkStyle(t.displayLarge),
    displayMedium: _shrinkStyle(t.displayMedium),
    displaySmall: _shrinkStyle(t.displaySmall),
    headlineLarge: _shrinkStyle(t.headlineLarge),
    headlineMedium: _shrinkStyle(t.headlineMedium),
    headlineSmall: _shrinkStyle(t.headlineSmall),
    titleLarge: _shrinkStyle(t.titleLarge),
    titleMedium: _shrinkStyle(t.titleMedium),
    titleSmall: _shrinkStyle(t.titleSmall),
    bodyLarge: _shrinkStyle(t.bodyLarge),
    bodyMedium: _shrinkStyle(t.bodyMedium),
    bodySmall: _shrinkStyle(t.bodySmall),
    labelLarge: _shrinkStyle(t.labelLarge),
    labelMedium: _shrinkStyle(t.labelMedium),
    labelSmall: _shrinkStyle(t.labelSmall),
  );

  static TextStyle? _shrinkStyle(TextStyle? style) {
    if (style == null) return null;
    final double? size = style.fontSize;
    return style.copyWith(
      fontSize: size == null ? null : reduced(size),
    );
  }

  /// Explicit style at an exact size using Wizzo's body face (Poppins).
  static TextStyle w(
    double size, {
    int weight = 400,
    double? height,
    double? letterSpacing,
    Color? color,
  }) => GoogleFonts.poppins(
    fontSize: reduced(size),
    fontWeight: _fontWeight(weight),
    height: height,
    letterSpacing: letterSpacing,
    color: color,
  );

  static FontWeight _fontWeight(int weight) => switch (weight) {
    >= 900 => FontWeight.w900,
    >= 800 => FontWeight.w800,
    >= 700 => FontWeight.w700,
    >= 600 => FontWeight.w600,
    >= 500 => FontWeight.w500,
    _ => FontWeight.w400,
  };
}
