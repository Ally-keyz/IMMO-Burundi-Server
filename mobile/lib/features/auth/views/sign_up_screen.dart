import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/utils/msisdn.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../data/auth_controller.dart';
import '../data/auth_return_path.dart';
import '../widgets/auth_widgets.dart';

/// Create an account, styled exactly like the Wizzo marketplace two-step
/// sign-up wizard.
class SignUpScreen extends ConsumerStatefulWidget {
  const SignUpScreen({super.key, this.from});

  /// Location to return to after registering, from `?from=`.
  final String? from;

  @override
  ConsumerState<SignUpScreen> createState() => _SignUpScreenState();
}

class _SignUpScreenState extends ConsumerState<SignUpScreen> {
  final TextEditingController _firstName = TextEditingController();
  final TextEditingController _lastName = TextEditingController();
  final TextEditingController _phone = TextEditingController();
  final TextEditingController _email = TextEditingController();
  final TextEditingController _password = TextEditingController();
  final TextEditingController _confirm = TextEditingController();

  int _step = 0;
  bool _busy = false;
  bool _agreed = false;
  String? _firstNameError;
  String? _lastNameError;
  String? _phoneError;
  String? _emailError;
  String? _passwordError;
  String? _confirmError;
  String? _formError;

  @override
  void dispose() {
    _firstName.dispose();
    _lastName.dispose();
    _phone.dispose();
    _email.dispose();
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  static const int _minPassword = 8;

  void _next() {
    final AppLocalizations l10n = AppLocalizations.of(context);

    final String firstName = _firstName.text.trim();
    final String lastName = _lastName.text.trim();
    final String phoneText = _phone.text.trim();
    final String email = _email.text.trim();

    final String? firstNameError = firstName.isEmpty
        ? l10n.authNameRequired
        : null;
    final String? lastNameError = lastName.isEmpty
        ? l10n.authNameRequired
        : null;
    final String? phoneError = phoneText.isEmpty
        ? l10n.authPhoneRequired
        : null;
    // Email is optional (the API stores a bare Burundi phone number without
    // one), but when provided it has to look like an address.
    final String? emailError = email.isEmpty
        ? null
        : (RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email)
            ? null
            : l10n.profileEmailInvalid);

    setState(() {
      _firstNameError = firstNameError;
      _lastNameError = lastNameError;
      _phoneError = phoneError;
      _emailError = emailError;
      _formError = null;
    });
    if (firstNameError != null ||
        lastNameError != null ||
        phoneError != null ||
        emailError != null) {
      return;
    }
    setState(() => _step = 1);
  }

  String _normalizedPhone() {
    final String raw = _phone.text.trim();
    final String normalized = normalizeMsisdn(raw);
    return normalized.isEmpty ? raw : normalized;
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    final AppLocalizations l10n = AppLocalizations.of(context);

    final String? passwordError = _password.text.length < _minPassword
        ? l10n.authPasswordPlaceholder
        : null;
    final String? confirmError = _confirm.text != _password.text
        ? l10n.authPasswordMismatch
        : null;

    setState(() {
      _passwordError = passwordError;
      _confirmError = confirmError;
      _formError = null;
    });
    if (passwordError != null || confirmError != null) return;
    if (!_agreed) {
      setState(() => _formError = l10n.authTerms);
      return;
    }

    setState(() => _busy = true);
    try {
      await ref
          .read(authControllerProvider.notifier)
          .register(
            firstName: _firstName.text.trim(),
            lastName: _lastName.text.trim(),
            phone: _normalizedPhone(),
            email: _email.text.trim(),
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
                        const Center(child: ImmoAppMark(size: 40)),
                        const SizedBox(height: 16),
                        Text(
                          l10n.authSignUpTitle,
                          textAlign: TextAlign.center,
                          style: theme.textTheme.headlineSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          l10n.authSignUpSubtitle,
                          textAlign: TextAlign.center,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: 24),
                        if (_step == 0) ...<Widget>[
                          WizzoAuthField(
                            controller: _firstName,
                            label: l10n.authFirstName,
                            hint: l10n.authNamePlaceholder,
                            prefixIcon: Icons.person_outline,
                            textCapitalization: TextCapitalization.words,
                            textInputAction: TextInputAction.next,
                            error: _firstNameError,
                          ),
                          const SizedBox(height: 16),
                          WizzoAuthField(
                            controller: _lastName,
                            label: l10n.authLastName,
                            hint: l10n.authNamePlaceholder,
                            prefixIcon: Icons.person_outline,
                            textCapitalization: TextCapitalization.words,
                            textInputAction: TextInputAction.next,
                            error: _lastNameError,
                          ),
                          const SizedBox(height: 16),
                          WizzoAuthField(
                            controller: _phone,
                            label: l10n.authPhone,
                            hint: l10n.authPhonePlaceholder,
                            prefixIcon: Icons.phone_outlined,
                            keyboardType: TextInputType.phone,
                            textInputAction: TextInputAction.next,
                            formatter: const MsisdnFormatter(),
                            error: _phoneError,
                          ),
                          const SizedBox(height: 16),
                          WizzoAuthField(
                            controller: _email,
                            label: l10n.authEmail,
                            hint: l10n.authEmailPlaceholder,
                            prefixIcon: Icons.alternate_email,
                            keyboardType: TextInputType.emailAddress,
                            textInputAction: TextInputAction.next,
                            error: _emailError,
                          ),
                        ] else ...<Widget>[
                          WizzoAuthField(
                            controller: _password,
                            label: l10n.authPassword,
                            hint: l10n.authPasswordPlaceholder,
                            prefixIcon: Icons.lock_outline,
                            obscure: true,
                            obscureToggle: true,
                            textInputAction: TextInputAction.next,
                            error: _passwordError,
                          ),
                          const SizedBox(height: 16),
                          WizzoAuthField(
                            controller: _confirm,
                            label: l10n.authConfirmPassword,
                            hint: l10n.authPasswordPlaceholder,
                            prefixIcon: Icons.lock_outline,
                            obscure: true,
                            obscureToggle: true,
                            textInputAction: TextInputAction.done,
                            error: _confirmError,
                            onSubmitted: (_) => _submit(),
                          ),
                          const SizedBox(height: 16),
                          GestureDetector(
                            onTap: () => setState(() => _agreed = !_agreed),
                            behavior: HitTestBehavior.opaque,
                            child: Row(
                              children: <Widget>[
                                SizedBox(
                                  height: 24,
                                  width: 24,
                                  child: Checkbox(
                                    value: _agreed,
                                    onChanged: (bool? v) =>
                                        setState(() => _agreed = v ?? false),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text.rich(
                                    TextSpan(
                                      style: theme.textTheme.bodySmall?.copyWith(
                                        color: scheme.onSurfaceVariant,
                                      ),
                                      children: <InlineSpan>[
                                        TextSpan(
                                          text: '${l10n.authTermsPrefix} ',
                                        ),
                                        TextSpan(
                                          text: l10n.authTermsLink,
                                          style: theme.textTheme.bodySmall
                                              ?.copyWith(
                                                color: scheme.onSurface,
                                                fontWeight: FontWeight.w600,
                                              ),
                                        ),
                                        const TextSpan(text: '.'),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                        if (_formError != null) ...<Widget>[
                          const SizedBox(height: 12),
                          WizzoAuthError(message: _formError!),
                        ],
                        const SizedBox(height: 24),
                        SizedBox(
                          height: 52,
                          child: FilledButton(
                            onPressed: _busy
                                ? null
                                : (_step == 0 ? _next : _submit),
                            child: _busy
                                ? const AuthInlineLoader()
                                : Text(
                                    _step == 0
                                        ? l10n.commonContinue
                                        : l10n.navRegister,
                                  ),
                          ),
                        ),
                        const SizedBox(height: 20),
                        WizzoStepBars(count: 2, index: _step),
                        const SizedBox(height: 16),
                        Wrap(
                          alignment: WrapAlignment.center,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: <Widget>[
                            Text(
                              l10n.authHasAccount,
                              textAlign: TextAlign.center,
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                            TextButton(
                              onPressed: () => context.canPop()
                                  ? context.pop()
                                  : context.go('/auth/sign-in'),
                              child: Text(l10n.authLogin),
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
              Positioned(
                top: 16,
                left: 8,
                child: IconButton(
                  onPressed: _step > 0
                      ? () => setState(() => _step = 0)
                      : () => context.canPop()
                            ? context.pop()
                            : context.go('/landing'),
                  icon: const Icon(Icons.arrow_back),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
