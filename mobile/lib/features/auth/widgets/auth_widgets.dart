import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../app/theme/auth_theme.dart';
import '../../../app/theme/responsive.dart';
import '../../../app/theme/app_spacing.dart';

/// Screen chrome shared by onboarding, sign-in, sign-up and account setup: a
/// deep-blue header band, a light card that curves up into it, and an optional
/// footer pinned above the safe area.
///
/// The card scrolls when the keyboard opens; [footer] stays put, so the guest
/// link is never pushed off-screen or hidden behind the keyboard.
class AuthScaffold extends StatelessWidget {
  const AuthScaffold({
    required this.children,
    super.key,
    this.title,
    this.subtitle,
    this.compactHeader = false,
    this.showLogoBadge = true,
    this.footer,
  });

  /// App name shown large on the band. Omitted on the compact variant, which
  /// shows only a thin strip of the band behind the card.
  final String? title;
  final String? subtitle;

  /// Sign-up uses the thin-strip variant of the reference: no band text, just
  /// enough deep blue for the card's curve to read against.
  final bool compactHeader;

  /// The logo badge sits on the right edge where band and card meet.
  final bool showLogoBadge;

  final List<Widget> children;

  /// Pinned below the card, above the keyboard and the system gesture area.
  final Widget? footer;

  static const double _badgeSize = 76;

  @override
  Widget build(BuildContext context) {
    final double topInset = MediaQuery.paddingOf(context).top;
    final double bandHeight = compactHeader
        ? topInset + AppSpacing.xl
        : topInset + 150;

    return Scaffold(
      backgroundColor: AuthColors.deepBlue,
      resizeToAvoidBottomInset: true,
      body: Column(
        children: <Widget>[
          Expanded(
            child: LayoutBuilder(
              builder: (BuildContext context, BoxConstraints constraints) {
                // The card must reach the bottom of the screen on tall
                // displays and still scroll on short ones. A fill sliver
                // would force a tight height on the form and overflow it, and
                // IntrinsicHeight mis-measures an Expanded branch, so the
                // minimum comes straight from the layout constraints.
                final double cardMin = (constraints.maxHeight - bandHeight)
                    .clamp(0.0, double.infinity);
                return SingleChildScrollView(
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      AuthHeader(
                        title: title,
                        subtitle: subtitle,
                        height: bandHeight,
                        compact: compactHeader,
                      ),
                      ConstrainedBox(
                        constraints: BoxConstraints(minHeight: cardMin),
                        child: _AuthEnterTransition(
                          child: Stack(
                            fit: StackFit.passthrough,
                            clipBehavior: Clip.none,
                            children: <Widget>[
                              AuthCard(
                                badgeClearance: showLogoBadge
                                    ? _badgeSize / 2
                                    : 0,
                                child: ResponsiveCenter(
                                  maxWidth: 520,
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: AppSpacing.xxl,
                                    ),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.stretch,
                                      children: children,
                                    ),
                                  ),
                                ),
                              ),
                              if (showLogoBadge)
                                const Positioned(
                                  top: -_badgeSize / 2,
                                  right: AppSpacing.xxl,
                                  child: AuthLogoBadge(size: _badgeSize),
                                ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
          if (footer != null)
            Container(
              decoration: const BoxDecoration(
                color: AuthColors.softBlueWhite,
                border: Border(top: BorderSide(color: AuthColors.hairline)),
              ),
              child: SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    vertical: AppSpacing.sm,
                  ),
                  child: footer,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// One fade-and-rise for the whole card; under the 300ms ceiling.
class _AuthEnterTransition extends StatelessWidget {
  const _AuthEnterTransition({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween<double>(begin: 0, end: 1),
    duration: AuthMotion.enter,
    curve: AuthMotion.enterCurve,
    builder: (BuildContext context, double t, Widget? child) => Opacity(
      opacity: t,
      child: Transform.translate(offset: Offset(0, (1 - t) * 24), child: child),
    ),
    child: child,
  );
}

/// The deep-blue band: app name in large white slab, a smaller tagline beneath.
class AuthHeader extends StatelessWidget {
  const AuthHeader({
    required this.height,
    super.key,
    this.title,
    this.subtitle,
    this.compact = false,
  });

  /// Minimum band height; the band grows if the text needs more room.
  final double height;
  final String? title;
  final String? subtitle;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return Container(
      // A minimum, not a fixed height: at a large text scale the app name
      // wraps to two lines, and a hard height would overflow the column.
      constraints: BoxConstraints(minHeight: height),
      width: double.infinity,
      color: AuthColors.deepBlue,
      padding: EdgeInsets.only(
        top: MediaQuery.paddingOf(context).top + AppSpacing.md,
        left: AppSpacing.xxl,
        // Room for the logo badge on the right.
        right: 120,
        bottom: AppSpacing.md,
      ),
      child: compact
          ? const SizedBox.shrink()
          : Semantics(
              header: true,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    title ?? '',
                    style: AuthTypography.display(
                      30,
                      letterSpacing: 0.5,
                      color: AuthColors.white,
                    ),
                  ),
                  if (subtitle != null) ...<Widget>[
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      subtitle!,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AuthTypography.body(14, color: AuthColors.whiteSoft),
                    ),
                  ],
                ],
              ),
            ),
    );
  }
}

/// Circular white badge with the app logo, overlapping the band's edge.
class AuthLogoBadge extends StatelessWidget {
  const AuthLogoBadge({super.key, this.size = 76});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: size,
      width: size,
      decoration: const BoxDecoration(
        color: AuthColors.white,
        shape: BoxShape.circle,
        boxShadow: AuthShadows.badge,
      ),
      padding: EdgeInsets.zero,
      child: Semantics(
        label: 'IMMO BURUNDI logo',
        image: true,
        child: Center(
          child: Image.asset(
            'assets/images/logo-crop.png',
            height: 40,
            fit: BoxFit.contain,
          ),
        ),
      ),
    );
  }
}

/// The light container whose top-right corner sweeps up into the band.
///
/// The decorated surface fills whatever height the parent offers; the content
/// keeps its natural height so the screen's intrinsic pass can measure it —
/// that is what lets a long form scroll instead of overflow.
class AuthCard extends StatelessWidget {
  const AuthCard({required this.child, super.key, this.badgeClearance = 0});

  final Widget child;

  /// Extra top padding so content clears the badge that overlaps the edge.
  final double badgeClearance;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: <Widget>[
        const Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: AuthColors.softBlueWhite,
              borderRadius: AuthRadii.brCard,
              boxShadow: AuthShadows.card,
            ),
          ),
        ),
        Padding(
          padding: EdgeInsets.only(top: AppSpacing.xxl + badgeClearance),
          child: child,
        ),
      ],
    );
  }
}

/// Floating-label text field in the reference style: the label sits on the
/// field's top border, the fill is white, and on focus the border and label
/// turn primary blue.
class FloatingLabelInput extends StatefulWidget {
  const FloatingLabelInput({
    required this.controller,
    required this.label,
    super.key,
    this.hint,
    this.keyboardType,
    this.textInputAction,
    this.errorText,
    this.obscure = false,
    this.enabled = true,
    this.prefixIcon,
    this.formatter,
    this.onSubmitted,
    this.onChanged,
    this.textCapitalization = TextCapitalization.none,
  });

  final TextEditingController controller;
  final String label;
  final String? hint;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final String? errorText;
  final bool obscure;
  final bool enabled;
  final IconData? prefixIcon;
  final TextInputFormatter? formatter;
  final ValueChanged<String>? onSubmitted;

  /// Lets the parent clear a stale form error on the first keystroke.
  final ValueChanged<String>? onChanged;
  final TextCapitalization textCapitalization;

  @override
  State<FloatingLabelInput> createState() => _FloatingLabelInputState();
}

class _FloatingLabelInputState extends State<FloatingLabelInput> {
  late bool _obscured = widget.obscure;

  OutlineInputBorder _border(Color color, [double width = 1.2]) =>
      OutlineInputBorder(
        borderRadius: BorderRadius.circular(AuthRadii.field),
        borderSide: BorderSide(color: color, width: width),
      );

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AuthRadii.field),
        boxShadow: AuthShadows.field,
      ),
      child: TextField(
        controller: widget.controller,
        obscureText: _obscured,
        enabled: widget.enabled,
        keyboardType: widget.keyboardType,
        textInputAction: widget.textInputAction,
        textCapitalization: widget.textCapitalization,
        inputFormatters: widget.formatter == null
            ? null
            : <TextInputFormatter>[widget.formatter!],
        onSubmitted: widget.onSubmitted,
        onChanged: widget.onChanged,
        style: AuthTypography.body(
          15,
          weight: FontWeight.w500,
          color: AuthColors.deepBlue,
        ),
        decoration: InputDecoration(
          labelText: widget.label,
          hintText: widget.hint,
          errorText: widget.errorText,
          filled: true,
          fillColor: AuthColors.white,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg,
            vertical: AppSpacing.lg,
          ),
          labelStyle: AuthTypography.body(14, color: AuthColors.muted),
          floatingLabelStyle: AuthTypography.body(
            13,
            weight: FontWeight.w600,
            color: widget.errorText != null
                ? AuthColors.error
                : AuthColors.primaryBlue,
          ),
          hintStyle: AuthTypography.body(14, color: AuthColors.muted),
          errorStyle: AuthTypography.body(12, color: AuthColors.error),
          prefixIcon: widget.prefixIcon == null
              ? null
              : Icon(widget.prefixIcon, size: 20, color: AuthColors.primaryBlue),
          suffixIcon: widget.obscure
              ? IconButton(
                  icon: Icon(
                    _obscured
                        ? Icons.visibility_outlined
                        : Icons.visibility_off_outlined,
                    size: 20,
                    color: AuthColors.muted,
                  ),
                  tooltip: _obscured ? 'Show password' : 'Hide password',
                  onPressed: () => setState(() => _obscured = !_obscured),
                )
              : null,
          border: _border(AuthColors.border),
          enabledBorder: _border(AuthColors.border),
          focusedBorder: _border(AuthColors.primaryBlue, 1.6),
          errorBorder: _border(AuthColors.error),
          focusedErrorBorder: _border(AuthColors.error, 1.6),
        ),
      ),
    );
  }
}

/// The yellow call to action: deep-blue bold slab text, asymmetric pill,
/// subtle shadow, a visible pressed state and an optional loading spinner.
class AuthPrimaryButton extends StatelessWidget {
  const AuthPrimaryButton({
    required this.label,
    required this.onPressed,
    super.key,
    this.loading = false,
    this.expand = true,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool loading;
  final bool expand;

  bool get _enabled => onPressed != null && !loading;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      enabled: _enabled,
      label: label,
      child: Container(
        width: expand ? double.infinity : null,
        decoration: BoxDecoration(
          borderRadius: AuthRadii.brPill,
          boxShadow: _enabled ? AuthShadows.cta : const <BoxShadow>[],
        ),
        child: Material(
          color: _enabled
              ? AuthColors.accentYellow
              : AuthColors.accentYellow.withValues(alpha: 0.45),
          borderRadius: AuthRadii.brPill,
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: _enabled
                ? () {
                    HapticFeedback.lightImpact();
                    onPressed!();
                  }
                : null,
            highlightColor: AuthColors.accentYellowPressed,
            splashColor: AuthColors.accentYellowPressed.withValues(alpha: 0.5),
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                minHeight: AppSpacing.tapTarget,
                minWidth: AppSpacing.tapTarget,
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.xxl,
                  vertical: AppSpacing.md,
                ),
                child: Center(
                  widthFactor: expand ? null : 1,
                  child: loading
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.2,
                            valueColor: AlwaysStoppedAnimation<Color>(
                              AuthColors.deepBlue,
                            ),
                          ),
                        )
                      : Text(
                          label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AuthTypography.display(
                            16,
                            letterSpacing: 0.2,
                          ),
                        ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// White button with a primary-blue outline — the register action on
/// onboarding and the inverse of [AuthPrimaryButton].
class AuthOutlinedButton extends StatelessWidget {
  const AuthOutlinedButton({
    required this.label,
    required this.onPressed,
    super.key,
    this.expand = true,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool expand;

  @override
  Widget build(BuildContext context) {
    final bool enabled = onPressed != null;
    return Semantics(
      button: true,
      enabled: enabled,
      label: label,
      child: Material(
        color: AuthColors.white,
        borderRadius: AuthRadii.brPill,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: enabled
              ? () {
                  HapticFeedback.lightImpact();
                  onPressed!();
                }
              : null,
          child: Container(
            width: expand ? double.infinity : null,
            constraints: const BoxConstraints(
              minHeight: AppSpacing.tapTarget,
              minWidth: AppSpacing.tapTarget,
            ),
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.xxl,
              vertical: AppSpacing.md,
            ),
            decoration: BoxDecoration(
              borderRadius: AuthRadii.brPill,
              border: Border.all(color: AuthColors.primaryBlue, width: 1.5),
            ),
            child: Center(
              widthFactor: expand ? null : 1,
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AuthTypography.display(
                  16,
                  letterSpacing: 0.2,
                  color: enabled
                      ? AuthColors.primaryBlue
                      : AuthColors.primaryBlue.withValues(alpha: 0.45),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Primary-blue text link ("Forgot password?", "Continue as guest", …) with a
/// real tap target so accessibility audits don't flag it.
///
/// Shrink-wraps itself; callers position it with `Align` or `Expanded`.
class AuthTextLink extends StatelessWidget {
  const AuthTextLink({required this.label, required this.onPressed, super.key});

  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(AppRadii.sm),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: AppSpacing.tapTarget),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Text(
                  label,
                  maxLines: 2,
                  style: AuthTypography.body(
                    14,
                    weight: FontWeight.w600,
                    color: AuthColors.primaryBlue,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// White, lightly bordered provider button ("Continue with Google"). The icon
/// keeps the provider's own brand colours — that is the provider's mark, not
/// UI chrome.
class SocialButton extends StatelessWidget {
  const SocialButton({
    required this.label,
    required this.icon,
    required this.onPressed,
    super.key,
    this.loading = false,
  });

  final String label;
  final Widget icon;
  final VoidCallback? onPressed;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    final bool enabled = onPressed != null && !loading;
    return Semantics(
      button: true,
      enabled: enabled,
      label: label,
      child: Material(
        color: AuthColors.white,
        borderRadius: BorderRadius.circular(AuthRadii.social),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: enabled ? onPressed : null,
          child: Container(
            constraints: const BoxConstraints(minHeight: AppSpacing.tapTarget),
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.lg,
              vertical: AppSpacing.md,
            ),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AuthRadii.social),
              border: Border.all(color: AuthColors.border),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: <Widget>[
                SizedBox(height: 22, width: 22, child: icon),
                const SizedBox(width: AppSpacing.md),
                Flexible(
                  child: loading
                      ? const SizedBox(
                          height: 18,
                          width: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            valueColor: AlwaysStoppedAnimation<Color>(
                              AuthColors.primaryBlue,
                            ),
                          ),
                        )
                      : Text(
                          label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AuthTypography.body(
                            15,
                            weight: FontWeight.w600,
                            color: AuthColors.deepBlue,
                          ),
                        ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Google's four-colour "G", drawn so no image asset is needed.
class GoogleMark extends StatelessWidget {
  const GoogleMark({super.key});

  @override
  Widget build(BuildContext context) =>
      const CustomPaint(painter: _GoogleMarkPainter());
}

class _GoogleMarkPainter extends CustomPainter {
  const _GoogleMarkPainter();

  static const Color _blue = Color(0xFF4285F4);
  static const Color _green = Color(0xFF34A853);
  static const Color _yellow = Color(0xFFFBBC05);
  static const Color _red = Color(0xFFEA4335);

  @override
  void paint(Canvas canvas, Size size) {
    final double w = size.width;
    final Paint paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.22;
    final Rect rect = Rect.fromLTWH(
      paint.strokeWidth / 2,
      paint.strokeWidth / 2,
      w - paint.strokeWidth,
      w - paint.strokeWidth,
    );
    const double start = -3.14 / 2; // top
    // Blue arc: top, clockwise across the right side.
    canvas.drawArc(rect, start, 1.9, false, paint..color = _blue);
    // Green arc: lower-right to bottom.
    canvas.drawArc(rect, start + 1.9, 1.1, false, paint..color = _green);
    // Yellow arc: bottom to lower-left.
    canvas.drawArc(rect, start + 3.0, 1.05, false, paint..color = _yellow);
    // Red arc: lower-left back to top.
    canvas.drawArc(rect, start + 4.05, 1.05, false, paint..color = _red);
    // The horizontal bar of the G.
    final Paint bar = Paint()
      ..color = _blue
      ..strokeWidth = w * 0.2
      ..strokeCap = StrokeCap.butt;
    final Offset c = rect.center;
    canvas.drawLine(Offset(c.dx, c.dy), Offset(rect.right, c.dy), bar);
  }

  @override
  bool shouldRepaint(_GoogleMarkPainter oldDelegate) => false;
}

/// The thin divider with a centred label: "or continue with".
class AuthOrDivider extends StatelessWidget {
  const AuthOrDivider({required this.label, super.key});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        const Expanded(child: Divider(color: AuthColors.border, thickness: 1)),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
          child: Text(
            label,
            style: AuthTypography.body(13, color: AuthColors.muted),
          ),
        ),
        const Expanded(child: Divider(color: AuthColors.border, thickness: 1)),
      ],
    );
  }
}

/// Theme override for the sign-in / sign-up screens so they render with the
/// Wizzo marketplace design: gold primary CTA, rounded-14 fields, gold focus
/// ring and 52px buttons.
ThemeData wizzoAuthTheme(BuildContext context) {
  const Color gold = Color(0xFFFFD60A);
  const Color goldDark = Color(0xFFE6BF00);
  final ThemeData base = Theme.of(context);
  const Radius r14 = Radius.circular(14);
  return base.copyWith(
    progressIndicatorTheme: const ProgressIndicatorThemeData(color: gold),
    colorScheme: base.colorScheme.copyWith(
      primary: gold,
      onPrimary: Colors.black,
      primaryContainer: const Color(0xFFFFF8C4),
      onPrimaryContainer: const Color(0xFF4D4000),
      errorContainer: const Color(0xFFFEE2E2),
      onErrorContainer: const Color(0xFF7F1D1D),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: const Color(0xFFFAFAFA),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      labelStyle: base.textTheme.bodyMedium?.copyWith(
        color: base.colorScheme.onSurfaceVariant,
      ),
      hintStyle: base.textTheme.bodyMedium?.copyWith(
        color: base.colorScheme.onSurfaceVariant,
      ),
      errorMaxLines: 2,
      border: const OutlineInputBorder(
        borderRadius: BorderRadius.all(r14),
        borderSide: BorderSide(color: Color(0xFFE4E4E7)),
      ),
      enabledBorder: const OutlineInputBorder(
        borderRadius: BorderRadius.all(r14),
        borderSide: BorderSide(color: Color(0xFFE4E4E7)),
      ),
      focusedBorder: const OutlineInputBorder(
        borderRadius: BorderRadius.all(r14),
        borderSide: BorderSide(color: gold, width: 2),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: const BorderRadius.all(r14),
        borderSide: BorderSide(color: base.colorScheme.error),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: const BorderRadius.all(r14),
        borderSide: BorderSide(color: base.colorScheme.error, width: 2),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: gold,
        foregroundColor: Colors.black,
        disabledBackgroundColor: gold.withValues(alpha: 0.4),
        disabledForegroundColor: Colors.black.withValues(alpha: 0.6),
        minimumSize: const Size(0, 52),
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.all(r14),
        ),
        textStyle: base.textTheme.titleMedium?.copyWith(
          fontWeight: FontWeight.w600,
        ),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: base.colorScheme.onSurface,
        side: const BorderSide(color: Color(0xFFE4E4E7)),
        minimumSize: const Size(0, 52),
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.all(r14),
        ),
        textStyle: base.textTheme.titleMedium?.copyWith(
          fontWeight: FontWeight.w500,
        ),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: base.colorScheme.onSurface,
        textStyle: base.textTheme.titleMedium?.copyWith(
          fontWeight: FontWeight.w600,
        ),
      ),
    ),
    checkboxTheme: CheckboxThemeData(
      fillColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.selected)
            ? goldDark
            : Colors.transparent,
      ),
      checkColor: const WidgetStatePropertyAll(Colors.black),
      side: const BorderSide(color: Color(0xFFE4E4E7), width: 1.5),
    ),
  );
}

/// Label-above text field matching the Wizzo auth forms.
class WizzoAuthField extends StatelessWidget {
  const WizzoAuthField({
    required this.controller,
    required this.label,
    super.key,
    this.hint,
    this.error,
    this.obscure = false,
    this.keyboardType,
    this.textInputAction,
    this.textCapitalization = TextCapitalization.none,
    this.prefixIcon,
    this.suffix,
    this.obscureToggle = false,
    this.formatter,
    this.onChanged,
    this.onSubmitted,
  });

  final TextEditingController controller;
  final String label;
  final String? hint;
  final String? error;
  final bool obscure;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final TextCapitalization textCapitalization;
  final IconData? prefixIcon;
  final Widget? suffix;
  final bool obscureToggle;
  final TextInputFormatter? formatter;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;

  @override
  Widget build(BuildContext context) {
    return _WizzoAuthFieldStateful(
      controller: controller,
      label: label,
      hint: hint,
      error: error,
      obscure: obscure,
      keyboardType: keyboardType,
      textInputAction: textInputAction,
      textCapitalization: textCapitalization,
      prefixIcon: prefixIcon,
      suffix: suffix,
      obscureToggle: obscureToggle,
      formatter: formatter,
      onChanged: onChanged,
      onSubmitted: onSubmitted,
    );
  }
}

class _WizzoAuthFieldStateful extends StatefulWidget {
  const _WizzoAuthFieldStateful({
    required this.controller,
    required this.label,
    this.hint,
    this.error,
    this.obscure = false,
    this.keyboardType,
    this.textInputAction,
    this.textCapitalization = TextCapitalization.none,
    this.prefixIcon,
    this.suffix,
    this.obscureToggle = false,
    this.formatter,
    this.onChanged,
    this.onSubmitted,
  });

  final TextEditingController controller;
  final String label;
  final String? hint;
  final String? error;
  final bool obscure;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final TextCapitalization textCapitalization;
  final IconData? prefixIcon;
  final Widget? suffix;
  final bool obscureToggle;
  final TextInputFormatter? formatter;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;

  @override
  State<_WizzoAuthFieldStateful> createState() =>
      _WizzoAuthFieldStatefulState();
}

class _WizzoAuthFieldStatefulState extends State<_WizzoAuthFieldStateful> {
  late bool _hidden = widget.obscure;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          widget.label,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: theme.colorScheme.onSurface,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 6),
        TextField(
          controller: widget.controller,
          obscureText: _hidden,
          keyboardType: widget.keyboardType,
          textInputAction: widget.textInputAction,
          textCapitalization: widget.textCapitalization,
          inputFormatters: widget.formatter == null
              ? null
              : <TextInputFormatter>[widget.formatter!],
          onChanged: widget.onChanged,
          onSubmitted: widget.onSubmitted,
          decoration: InputDecoration(
            hintText: widget.hint,
            errorText: widget.error,
            prefixIcon: widget.prefixIcon == null
                ? null
                : Icon(widget.prefixIcon, size: 20),
            suffixIcon: widget.obscureToggle
                ? IconButton(
                    icon: Icon(
                      _hidden
                          ? Icons.visibility_outlined
                          : Icons.visibility_off_outlined,
                      size: 20,
                    ),
                    onPressed: () => setState(() => _hidden = !_hidden),
                  )
                : widget.suffix,
          ),
        ),
      ],
    );
  }
}

/// Wizzo-style inline error banner.
class WizzoAuthError extends StatelessWidget {
  const WizzoAuthError({required this.message, super.key});

  final String message;

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: scheme.errorContainer,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.error_outline, size: 18, color: scheme.onErrorContainer),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: scheme.onErrorContainer,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Small horizontal gold progress bars used by the sign-up wizard.
class WizzoStepBars extends StatelessWidget {
  const WizzoStepBars({required this.count, required this.index, super.key});

  final int count;
  final int index;

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(count, (i) {
        final bool active = i <= index;
        return AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          margin: const EdgeInsets.symmetric(horizontal: 3),
          width: 28,
          height: 4,
          decoration: BoxDecoration(
            color: active ? const Color(0xFFFFD60A) : scheme.outlineVariant,
            borderRadius: BorderRadius.circular(4),
          ),
        );
      }),
    );
  }
}

/// White brand mark, like wizzo's `WAppMark`.
class ImmoAppMark extends StatelessWidget {
  const ImmoAppMark({super.key, this.size = 40});

  final double size;

  @override
  Widget build(BuildContext context) => Image.asset(
    Theme.of(context).brightness == Brightness.dark
        ? 'assets/images/logo-crop-light.png'
        : 'assets/images/logo-crop.png',
    height: size,
    fit: BoxFit.contain,
  );
}

/// Inline circular spinner for buttons.
class AuthInlineLoader extends StatelessWidget {
  const AuthInlineLoader({
    super.key,
    this.color = Colors.black,
    this.size = 20,
  });

  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: size,
    height: size,
    child: CircularProgressIndicator(strokeWidth: 2.5, color: color),
  );
}

/// Inline API error in the soft-red validation style.
///
/// The server's `message` is already localised per request language, so it is
/// shown verbatim.
class AuthErrorBanner extends StatelessWidget {
  const AuthErrorBanner({required this.message, super.key});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AuthColors.errorSoft,
        borderRadius: BorderRadius.circular(AppRadii.lg),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          const Icon(
            Icons.error_outline_rounded,
            size: 18,
            color: AuthColors.error,
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              message,
              style: AuthTypography.body(12.5, color: AuthColors.error),
            ),
          ),
        ],
      ),
    );
  }
}
