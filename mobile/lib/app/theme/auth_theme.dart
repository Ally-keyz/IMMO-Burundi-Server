import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Auth-flow design tokens, aligned to the Wizzo mobile palette.
///
/// Every colour, radius, shadow and duration those screens need lives here,
/// so no auth widget constructs a `Color` literal or a raw `BorderRadius`.
///
/// The palette is fixed: the header band must stay deep navy in both light and
/// dark mode (the reference has no dark variant), so these tokens deliberately
/// do not branch on brightness.
abstract final class AuthColors {
  /// Headers, links, focus states, icons (Wizzo info blue).
  static const Color primaryBlue = Color(0xFF3B82F6);

  /// Header band, headings, text on yellow (Wizzo navy).
  static const Color deepBlue = Color(0xFF0B0E1A);

  /// Primary CTA buttons, highlights (Wizzo gold).
  static const Color accentYellow = Color(0xFFFFD60A);

  /// Accent pressed state (Wizzo gold-dark).
  static const Color accentYellowPressed = Color(0xFFE6BF00);

  /// Cards, input backgrounds, text on navy.
  static const Color white = Color(0xFFFFFFFF);

  /// Text on the navy band that is not the headline.
  static const Color whiteSoft = Color(0xCCFFFFFF);

  /// Screen/card background (Wizzo light background).
  static const Color softBlueWhite = Color(0xFFFFFFFF);

  /// Labels, placeholders, helper text.
  static const Color muted = Color(0xFF71717A);

  /// Input border — a tint of [muted].
  static const Color border = Color(0xFFE4E4E7);

  /// Hairline under headers and above footers — a tint of [muted].
  static const Color hairline = Color(0xFFF4F4F5);

  /// Validation only.
  static const Color error = Color(0xFFEF4444);

  /// Validation banner background — a tint of [error].
  static const Color errorSoft = Color(0xFFFEE2E2);
}

/// Wizzo's body/heading face: Poppins via `google_fonts`.
abstract final class AuthTypography {
  static const String displayFamily = 'Poppins';

  static double _reduced(double size) {
    final double next = size - 3;
    return next < 7 ? 7 : next;
  }

  static TextStyle display(
    double size, {
    FontWeight weight = FontWeight.w700,
    double? height,
    double? letterSpacing,
    Color color = AuthColors.deepBlue,
  }) => GoogleFonts.poppins(
    fontSize: _reduced(size),
    fontWeight: weight,
    height: height,
    letterSpacing: letterSpacing,
    color: color,
  );

  static TextStyle body(
    double size, {
    FontWeight weight = FontWeight.w400,
    double? height,
    Color color = AuthColors.muted,
  }) => GoogleFonts.poppins(
    fontSize: _reduced(size),
    fontWeight: weight,
    height: height,
    color: color,
  );
}

/// Corners for the auth surfaces.
abstract final class AuthRadii {
  /// Inputs and small cards.
  static const double field = 16;

  /// Social buttons.
  static const double social = 16;

  /// The curved card's small corner.
  static const double cardSmall = 24;

  /// The curved card's sweeping corner (top-right).
  static const double cardSweep = 64;

  /// The yellow pill, slightly asymmetric like the reference.
  static const BorderRadius brPill = BorderRadius.only(
    topLeft: Radius.circular(28),
    topRight: Radius.circular(28),
    bottomRight: Radius.circular(28),
    bottomLeft: Radius.circular(12),
  );

  /// The curved card that overlaps the header band.
  static const BorderRadius brCard = BorderRadius.only(
    topLeft: Radius.circular(cardSmall),
    topRight: Radius.circular(cardSweep),
  );
}

/// Soft, low-elevation shadows; tinted with [AuthColors.deepBlue] so nothing
/// reads as black.
abstract final class AuthShadows {
  static const List<BoxShadow> card = <BoxShadow>[
    BoxShadow(color: Color(0x140B2A6F), blurRadius: 24, offset: Offset(0, -4)),
  ];
  static const List<BoxShadow> badge = <BoxShadow>[
    BoxShadow(color: Color(0x260B2A6F), blurRadius: 16, offset: Offset(0, 6)),
  ];
  static const List<BoxShadow> field = <BoxShadow>[
    BoxShadow(color: Color(0x0F0B2A6F), blurRadius: 10, offset: Offset(0, 3)),
  ];
  static const List<BoxShadow> cta = <BoxShadow>[
    BoxShadow(color: Color(0x330B2A6F), blurRadius: 14, offset: Offset(0, 6)),
  ];
}

/// All under the 300ms ceiling the brief sets.
abstract final class AuthMotion {
  static const Duration enter = Duration(milliseconds: 260);
  static const Duration fade = Duration(milliseconds: 200);
  static const Duration press = Duration(milliseconds: 120);
  static const Curve enterCurve = Curves.easeOutCubic;
}
