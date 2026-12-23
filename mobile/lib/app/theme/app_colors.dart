import 'package:flutter/material.dart';

/// Every colour in the app lives here.
///
/// Values are copied verbatim from the website design tokens:
///  * light neutrals  — `apps/web/src/index.css` `:root`
///  * dark neutrals   — `apps/web/src/index.css` `.dark`
///  * brand + accent  — `apps/web/tailwind.config.js`
///
/// The website does not redefine `--immo-brand` or `--immo-accent` in dark mode,
/// so brand blue and the Wizzo gold accent are constant across both modes and only
/// the neutrals invert. That is reproduced exactly.
///
/// Widgets must never construct a `Color` literal. Read from
/// `Theme.of(context).colorScheme` or the `ImmoTokens` extension instead.
abstract final class AppColors {
  // ---- brand & accents (identical in both modes) --------------------------
  static const Color brand = Color(0xFF3B82F6);
  static const Color brandDeep = Color(0xFF2563EB);
  static const Color brandTint = Color(0xFFDBEAFE);
  static const Color accent = Color(0xFFFFD60A);
  static const Color accentStrong = Color(0xFFE6BF00);
  static const Color onAccent = Color(0xFF000000);
  static const Color tileNavy = Color(0xFF0B0E1A);
  static const Color verified = Color(0xFF22C55E);
  static const Color partial = Color(0xFFEAB308);
  static const Color orange = Color(0xFFF97316);
  static const Color danger = Color(0xFFEF4444);

  // ---- light neutrals -----------------------------------------------------
  static const Color lightBg = Color(0xFFFFFFFF);
  static const Color lightSurface = Color(0xFFFFFFFF);
  static const Color lightText = Color(0xFF18181B);
  static const Color lightText2 = Color(0xFF71717A);
  static const Color lightText3 = Color(0xFFA1A1AA);
  static const Color lightPlaceholder = Color(0xFF71717A);
  static const Color lightField = Color(0xFFF4F4F5);
  static const Color lightBorder = Color(0xFFE4E4E7);
  static const Color lightSubtle = Color(0xFFF4F4F5);
  static const Color lightInk = Color(0xFF18181B);
  static const Color lightInkOn = Color(0xFFFFFFFF);

  // ---- dark neutrals ------------------------------------------------------
  static const Color darkBg = Color(0xFF000000);
  static const Color darkSurface = Color(0xFF0A0A0A);
  static const Color darkText = Color(0xFFFAFAFA);
  static const Color darkText2 = Color(0xFFA1A1AA);
  static const Color darkText3 = Color(0xFF71717A);
  static const Color darkPlaceholder = Color(0xFF71717A);
  static const Color darkField = Color(0xFF141414);
  static const Color darkBorder = Color(0xFF262626);
  static const Color darkSubtle = Color(0xFF141414);
  static const Color darkInk = Color(0xFFFAFAFA);
  static const Color darkInkOn = Color(0xFF000000);

  // ---- mobile money provider brand colours (payment links) ---------------
  static const Color lumicash = Color(0xFFEE0033);
  static const Color ecocash = Color(0xFFFFCC00);
  static const Color ihela = Color(0xFF0F766E);
}

/// The palette resolved for the active brightness.
///
/// `AppColors` holds raw hex values because that is what the design system is
/// specified in; this is what widgets read, so no widget has to branch on
/// `Theme.of(context).brightness` and risk pairing a light surface with dark
/// body text.
@immutable
class AppPalette {
  const AppPalette({
    required this.bg,
    required this.surface,
    required this.text,
    required this.textSecondary,
    required this.textTertiary,
    required this.placeholder,
    required this.field,
    required this.border,
    required this.subtle,
    required this.ink,
    required this.inkOn,
  });

  final Color bg;
  final Color surface;
  final Color text;
  final Color textSecondary;
  final Color textTertiary;
  final Color placeholder;
  final Color field;
  final Color border;
  final Color subtle;
  final Color ink;
  final Color inkOn;

  static AppPalette of(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark ? dark : light;

  static const AppPalette light = AppPalette(
    bg: AppColors.lightBg,
    surface: AppColors.lightSurface,
    text: AppColors.lightText,
    textSecondary: AppColors.lightText2,
    textTertiary: AppColors.lightText3,
    placeholder: AppColors.lightPlaceholder,
    field: AppColors.lightField,
    border: AppColors.lightBorder,
    subtle: AppColors.lightSubtle,
    ink: AppColors.lightInk,
    inkOn: AppColors.lightInkOn,
  );

  static const AppPalette dark = AppPalette(
    bg: AppColors.darkBg,
    surface: AppColors.darkSurface,
    text: AppColors.darkText,
    textSecondary: AppColors.darkText2,
    textTertiary: AppColors.darkText3,
    placeholder: AppColors.darkPlaceholder,
    field: AppColors.darkField,
    border: AppColors.darkBorder,
    subtle: AppColors.darkSubtle,
    ink: AppColors.darkInk,
    inkOn: AppColors.darkInkOn,
  );
}
