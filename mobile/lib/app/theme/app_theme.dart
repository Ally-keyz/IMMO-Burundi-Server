import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'app_colors.dart';
import 'app_spacing.dart';
import 'app_tokens.dart';
import 'app_typography.dart';

/// Builds the light and dark `ThemeData` from [AppColors].
///
/// Two rules make this the only place colours are allowed:
///  1. no widget constructs a `Color` literal;
///  2. Wizzo gold and info blue are identical in both modes, exactly like
///     the website, where `.dark` only re-declares the neutrals.
abstract final class AppTheme {
  static ThemeData light() => _build(Brightness.light);
  static ThemeData dark() => _build(Brightness.dark);

  static ThemeData _build(Brightness brightness) {
    final bool isDark = brightness == Brightness.dark;

    final Color bg = isDark ? AppColors.darkBg : AppColors.lightBg;
    final Color surface = isDark
        ? AppColors.darkSurface
        : AppColors.lightSurface;
    final Color text = isDark ? AppColors.darkText : AppColors.lightText;
    final Color text2 = isDark ? AppColors.darkText2 : AppColors.lightText2;
    final Color field = isDark ? AppColors.darkField : AppColors.lightField;
    final Color border = isDark ? AppColors.darkBorder : AppColors.lightBorder;
    final Color ink = isDark ? AppColors.darkInk : AppColors.lightInk;
    final Color inkOn = isDark ? AppColors.darkInkOn : AppColors.lightInkOn;

    final ColorScheme scheme =
        ColorScheme.fromSeed(
          seedColor: AppColors.accent,
          brightness: brightness,
        ).copyWith(
          primary: AppColors.accent,
          onPrimary: AppColors.onAccent,
          primaryContainer: isDark
              ? const Color(0xFF403600)
              : const Color(0xFFFFF8C4),
          onPrimaryContainer: isDark
              ? const Color(0xFFFFE047)
              : const Color(0xFF4D4000),
          secondary: isDark
              ? const Color(0xFFA1A1AA)
              : const Color(0xFF71717A),
          onSecondary: isDark ? const Color(0xFF18181B) : Colors.white,
          secondaryContainer: isDark
              ? const Color(0xFF141414)
              : const Color(0xFFF4F4F5),
          onSecondaryContainer: text,
          tertiary: isDark ? const Color(0xFF60A5FA) : AppColors.brand,
          onTertiary: isDark ? const Color(0xFF05202F) : Colors.white,
          surface: surface,
          onSurface: text,
          onSurfaceVariant: text2,
          surfaceContainerHighest: isDark
              ? const Color(0xFF1C1C1C)
              : const Color(0xFFF0F0F2),
          outline: border,
          outlineVariant: isDark
              ? const Color(0xFF1F1F1F)
              : const Color(0xFFEEEEF0),
          error: isDark ? const Color(0xFFDC2626) : AppColors.danger,
          onError: Colors.white,
          errorContainer: isDark
              ? const Color(0xFF7F1D1D)
              : const Color(0xFFFEE2E2),
          onErrorContainer: isDark
              ? const Color(0xFFFCA5A5)
              : const Color(0xFF7F1D1D),
          inverseSurface: isDark ? const Color(0xFFFAFAFA) : const Color(0xFF18181B),
          inversePrimary: isDark ? AppColors.accentStrong : AppColors.tileNavy,
        );

    final TextTheme typography = AppTypography.textTheme(
      text,
      brightness: brightness,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      scaffoldBackgroundColor: bg,
      canvasColor: bg,
      textTheme: typography,
      extensions: <ThemeExtension<dynamic>>[
        isDark ? ImmoTokens.dark : ImmoTokens.light,
      ],

      appBarTheme: AppBarTheme(
        backgroundColor: surface,
        foregroundColor: text,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: typography.titleLarge?.copyWith(
          fontSize: 17,
          fontWeight: FontWeight.w700,
          color: text,
        ),
        iconTheme: IconThemeData(color: text, size: 24),
        systemOverlayStyle: isDark
            ? SystemUiOverlayStyle.light
            : SystemUiOverlayStyle.dark,
      ),

      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: surface,
        surfaceTintColor: Colors.transparent,
        indicatorColor: AppColors.accent.withValues(alpha: 0.2),
        height: 64,
        labelBehavior: NavigationDestinationLabelBehavior.onlyShowSelected,
        iconTheme: WidgetStateProperty.resolveWith((Set<WidgetState> states) {
          final bool selected = states.contains(WidgetState.selected);
          return IconThemeData(
            size: 24,
            color: selected ? AppColors.accent : text2,
          );
        }),
        labelTextStyle: WidgetStateProperty.resolveWith(
          (Set<WidgetState> states) => typography.labelSmall?.copyWith(
            color: states.contains(WidgetState.selected)
                ? AppColors.accent
                : text2,
          ),
        ),
      ),

      cardTheme: CardThemeData(
        color: surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: AppRadii.brLg,
          side: BorderSide(color: border),
        ),
      ),

      dividerTheme: DividerThemeData(color: border, thickness: 1, space: 1),

      chipTheme: ChipThemeData(
        backgroundColor: field,
        selectedColor: AppColors.accent,
        side: BorderSide(color: border),
        labelStyle: typography.labelLarge?.copyWith(color: text),
        shape: const RoundedRectangleBorder(borderRadius: AppRadii.brPill),
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.sm,
        ),
        showCheckmark: false,
      ),

      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: field,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.md,
        ),
        hintStyle: typography.bodyMedium?.copyWith(
          color: isDark
              ? AppColors.darkPlaceholder
              : AppColors.lightPlaceholder,
        ),
        labelStyle: typography.bodyMedium?.copyWith(color: text2),
        floatingLabelStyle: typography.bodyMedium?.copyWith(
          color: text,
          fontWeight: FontWeight.w500,
        ),
        helperStyle: typography.bodySmall?.copyWith(color: text2),
        errorStyle: typography.bodySmall?.copyWith(color: AppColors.danger),
        border: OutlineInputBorder(
          borderRadius: AppRadii.brMd,
          borderSide: BorderSide(color: border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: AppRadii.brMd,
          borderSide: BorderSide(color: border),
        ),
        focusedBorder: const OutlineInputBorder(
          borderRadius: AppRadii.brMd,
          borderSide: BorderSide(color: AppColors.accent, width: 2),
        ),
        errorBorder: const OutlineInputBorder(
          borderRadius: AppRadii.brMd,
          borderSide: BorderSide(color: AppColors.danger),
        ),
        focusedErrorBorder: const OutlineInputBorder(
          borderRadius: AppRadii.brMd,
          borderSide: BorderSide(color: AppColors.danger, width: 2),
        ),
      ),

      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.accent,
          foregroundColor: AppColors.onAccent,
          disabledBackgroundColor: AppColors.accent.withValues(alpha: 0.4),
          disabledForegroundColor: AppColors.onAccent.withValues(alpha: 0.6),
          // Width 0, not `Size.fromHeight` (which is `double.infinity` wide and
          // crashes any button laid out with unbounded width, e.g. in a `Row`).
          minimumSize: const Size(0, AppSpacing.tapTarget),
          textStyle: typography.titleMedium?.copyWith(
            fontWeight: FontWeight.w600,
          ),
          shape: const RoundedRectangleBorder(borderRadius: AppRadii.brPill),
        ),
      ),

      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: text,
          side: BorderSide(color: border),
          minimumSize: const Size(0, AppSpacing.tapTarget),
          textStyle: typography.titleMedium?.copyWith(
            fontWeight: FontWeight.w500,
          ),
          shape: const RoundedRectangleBorder(borderRadius: AppRadii.brPill),
        ),
      ),

      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: text,
          textStyle: typography.titleMedium?.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),
      ),

      // The site uses near-black pill buttons for its primary dark actions, and
      // Material's `secondary` slot is the natural home for them.
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: ButtonStyle(
          textStyle: WidgetStatePropertyAll<TextStyle>(
            typography.labelLarge?.copyWith(fontWeight: FontWeight.w500) ??
                const TextStyle(),
          ),
          side: WidgetStatePropertyAll<BorderSide>(BorderSide(color: border)),
          shape: const WidgetStatePropertyAll<OutlinedBorder>(
            RoundedRectangleBorder(borderRadius: AppRadii.brMd),
          ),
        ),
      ),

      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: surface,
        surfaceTintColor: Colors.transparent,
        modalBackgroundColor: surface,
        showDragHandle: true,
        dragHandleColor: border,
        shape: const RoundedRectangleBorder(borderRadius: AppRadii.brSheet),
        clipBehavior: Clip.antiAlias,
      ),

      dialogTheme: DialogThemeData(
        backgroundColor: surface,
        surfaceTintColor: Colors.transparent,
        shape: const RoundedRectangleBorder(borderRadius: AppRadii.brXl),
        titleTextStyle: typography.titleLarge,
        contentTextStyle: typography.bodyMedium,
      ),

      snackBarTheme: SnackBarThemeData(
        backgroundColor: ink,
        contentTextStyle: typography.bodyMedium?.copyWith(color: inkOn),
        actionTextColor: AppColors.accent,
        behavior: SnackBarBehavior.floating,
        shape: const RoundedRectangleBorder(borderRadius: AppRadii.brMd),
        insetPadding: const EdgeInsets.all(AppSpacing.lg),
        elevation: 6,
      ),

      listTileTheme: ListTileThemeData(
        iconColor: text,
        textColor: text,
        titleTextStyle: typography.bodyLarge,
        subtitleTextStyle: typography.bodyMedium?.copyWith(color: text2),
        shape: const RoundedRectangleBorder(borderRadius: AppRadii.brMd),
        minVerticalPadding: AppSpacing.md,
      ),

      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: AppColors.accent,
        linearTrackColor: field,
        circularTrackColor: border,
      ),

      splashFactory: InkSparkle.splashFactory,

      pageTransitionsTheme: const PageTransitionsTheme(
        builders: <TargetPlatform, PageTransitionsBuilder>{
          TargetPlatform.android: PredictiveBackPageTransitionsBuilder(),
          TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
        },
      ),
    );
  }
}
