import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Typography copied from the Wizzo mobile app
/// (`wizzo/mobile/lib/core/theme/app_theme.dart`).
///
/// Inter for the large display sizes and Poppins for headings, titles, body
/// and labels, with Wizzo's `headlineSmall` (20) and `titleLarge` (18)
/// overrides. Fonts are loaded through `google_fonts`, exactly like Wizzo.
abstract final class AppTypography {
  static TextTheme textTheme(
    Color color, {
    Brightness brightness = Brightness.light,
  }) {
    final TextTheme base = ThemeData(brightness: brightness).textTheme;
    final TextTheme body = GoogleFonts.interTextTheme(
      base,
    ).apply(bodyColor: color, displayColor: color);
    final TextTheme display = GoogleFonts.poppinsTextTheme(body);

    return display.copyWith(
      displayLarge: body.displayLarge,
      displayMedium: body.displayMedium,
      displaySmall: body.displaySmall,
      headlineLarge: display.headlineLarge,
      headlineMedium: display.headlineMedium,
      headlineSmall: display.headlineSmall?.copyWith(fontSize: 20),
      titleLarge: display.titleLarge?.copyWith(fontSize: 18),
      titleMedium: display.titleMedium,
      titleSmall: display.titleSmall,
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
    fontSize: size,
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
