import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/utils/msisdn.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../data/auth_controller.dart';
import '../data/auth_return_path.dart';
import '../widgets/auth_widgets.dart';

/// Sign in, styled exactly like the Wizzo marketplace login screen.
///
/// One field accepts either a phone number or an email address, because the API
/// resolves the identifier itself (`POST /auth/login` takes `identifier`).
class SignInScreen extends ConsumerStatefulWidget {
  const SignInScreen({super.key, this.from});

  /// Location to return to after signing in, from `?from=`.
  final String? from;

  @override
  ConsumerState<SignInScreen> createState() => _SignInScreenState();
}

class _SignInScreenState extends ConsumerState<SignInScreen> {
  final TextEditingController _identifier = TextEditingController();
  final TextEditingController _password = TextEditingController();

  bool _busy = false;
  String? _identifierError;
  String? _passwordError;
  String? _formError;

  @override
  void dispose() {
    _identifier.dispose();
    _password.dispose();
    super.dispose();
  }

  bool get _looksLikePhone => !_identifier.text.contains('@');

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    final AppLocalizations l10n = AppLocalizations.of(context);

    final String identifierText = _identifier.text.trim();
    final String identifierError;
    if (identifierText.isEmpty) {
      identifierError = l10n.authPhoneRequired;
    } else if (identifierText.contains('@')) {
      final bool valid = RegExp(
        r'^[^@\s]+@[^@\s]+\.[^@\s]+$',
      ).hasMatch(identifierText);
      identifierError = valid ? '' : '${l10n.authEmail} ${l10n.commonRequired}';
    } else {
      // Any non-empty phone is accepted here; the API decides whether it
      // matches a registered account. (Sign-up allows any phone too.)
      identifierError = '';
    }

    final String passwordError = _password.text.isEmpty
        ? l10n.authPasswordRequired
        : '';

    setState(() {
      _identifierError = identifierError.isEmpty ? null : identifierError;
      _passwordError = passwordError.isEmpty ? null : passwordError;
      _formError = null;
    });
    if (identifierError.isNotEmpty || passwordError.isNotEmpty) return;

    setState(() => _busy = true);
    try {
      final String normalizedIdentifier = _looksLikePhone
          ? normalizeMsisdn(identifierText)
          : identifierText;
      await ref
          .read(authControllerProvider.notifier)
          .signIn(
            identifier: normalizedIdentifier.isEmpty
                ? identifierText
                : normalizedIdentifier,
            password: _password.text,
          );
      if (mounted) context.go(authReturnPath(widget.from) ?? '/home');
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _formError = e.message);
    } on Object {
      if (!mounted) return;
      setState(() => _formError = 'Something went wrong.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  /// The API has no reset endpoint and the website has no reset page, so the
  /// link explains instead of leading to a dead screen.
  void _showForgotPasswordInfo() {
    final AppLocalizations l10n = AppLocalizations.of(context);
    showDialog<void>(
      context: context,
      builder: (BuildContext context) => AlertDialog(
        title: Text(l10n.authForgotPasswordTitle),
        content: Text(l10n.authForgotPasswordUnavailable),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(l10n.commonClose),
          ),
        ],
      ),
    );
  }

  void _goToSignUp() {
    final String? from = authReturnPath(widget.from);
    context.push(
      from == null
          ? '/auth/sign-up'
          : '/auth/sign-up?from=${Uri.encodeQueryComponent(from)}',
    );
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Theme(
      data: wizzoAuthTheme(context),
      child: Scaffold(
        body: SafeArea(
          child: Stack(
            children: <Widget>[
              Center(
                child: SingleChildScrollView(
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: 24,
                  ),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 420),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        Align(
                          alignment: Alignment.centerLeft,
                          child: IconButton(
                            onPressed: () => context.go('/landing'),
                            icon: const Icon(Icons.arrow_back),
                          ),
                        ),
                        const SizedBox(height: 24),
                        Text(
                          l10n.authWelcomeBack,
                          textAlign: TextAlign.center,
                          style: theme.textTheme.headlineSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          l10n.authLogInSubtitle,
                          textAlign: TextAlign.center,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: 24),
                        WizzoAuthField(
                          controller: _identifier,
                          label: '${l10n.authPhone} / ${l10n.authEmail}',
                          hint:
                              '${l10n.authPhonePlaceholder} / ${l10n.authEmailPlaceholder}',
                          prefixIcon: Icons.alternate_email,
                          keyboardType: TextInputType.emailAddress,
                          textInputAction: TextInputAction.next,
                          error: _identifierError,
                          onChanged: (_) => setState(() => _formError = null),
                        ),
                        const SizedBox(height: 16),
                        WizzoAuthField(
                          controller: _password,
                          label: l10n.authPassword,
                          hint: l10n.authPasswordPlaceholder,
                          obscure: true,
                          obscureToggle: true,
                          prefixIcon: Icons.lock_outline,
                          textInputAction: TextInputAction.done,
                          error: _passwordError,
                          onSubmitted: (_) => _submit(),
                        ),
                        if (_formError != null) ...<Widget>[
                          const SizedBox(height: 12),
                          WizzoAuthError(message: _formError!),
                        ],
                        const SizedBox(height: 24),
                        Align(
                          alignment: Alignment.centerRight,
                          child: TextButton(
                            onPressed: _showForgotPasswordInfo,
                            child: Text(l10n.authForgotPassword),
                          ),
                        ),
                        SizedBox(
                          height: 52,
                          child: FilledButton(
                            onPressed: _busy ? null : _submit,
                            child: _busy
                                ? const AuthInlineLoader()
                                : Text(l10n.authLogin),
                          ),
                        ),
                        const SizedBox(height: 24),
                        Wrap(
                          alignment: WrapAlignment.center,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: <Widget>[
                            Text(
                              l10n.authNoAccount,
                              textAlign: TextAlign.center,
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                            TextButton(
                              onPressed: _goToSignUp,
                              child: Text(l10n.authCreateAccount),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        SizedBox(
                          height: 52,
                          child: OutlinedButton(
                            onPressed: () => context.go('/home'),
                            child: Text(l10n.authContinueAsGuest),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const Positioned(top: 16, right: 20, child: ImmoAppMark()),
            ],
          ),
        ),
      ),
    );
  }
}
