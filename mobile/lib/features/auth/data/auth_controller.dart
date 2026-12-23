import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/models/user.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/network/dio_provider.dart';
import '../../../core/network/interceptors/refresh_interceptor.dart';
import '../../../core/storage/secure_token_store.dart';
import 'auth_state.dart';

/// Owns the session: bootstrap, sign in, sign out, and the token refresh the
/// Dio interceptor calls into.
///
/// The interceptor needs to refresh and to sign out, and this controller needs
/// `Dio` to sign in — a circular dependency if expressed with providers. Both
/// sides therefore meet at [SessionBridge]: the controller registers its
/// callbacks in [build], the interceptor invokes them lazily.
final StateNotifierProvider<AuthController, AuthState> authControllerProvider =
    StateNotifierProvider<AuthController, AuthState>(AuthController.new);

class AuthController extends StateNotifier<AuthState> {
  AuthController(this._ref) : super(const AuthUnknown()) {
    _ref.read(sessionBridgeProvider).refresh = _refresh;
    _ref.read(sessionBridgeProvider).signOut = _forceSignOut;
    _ref.read(sessionBridgeProvider).onApiError = _onApiError;
    unawaited(bootstrap());
  }

  final Ref _ref;

  ApiClient get _api => _ref.read(apiClientProvider);
  SecureTokenStore get _tokens => _ref.read(secureTokenStoreProvider);

  // ---------------------------------------------------------------------------
  // Bootstrap
  // ---------------------------------------------------------------------------

  /// Reads the token store and, if a refresh token exists, exchanges it for a
  /// session. Called once from the constructor; [bootstrap] is also exposed so
  /// a widget test can await it deterministically.
  ///
  /// Idempotent: the constructor's call and an awaited test call share one
  /// future, because a second refresh would present an already-rotated token and
  /// sign the user straight back out.
  Future<void> bootstrap() => _bootstrapping ??= _bootstrap();

  Future<void>? _bootstrapping;

  Future<void> _bootstrap() async {
    await _tokens.load();
    if (!mounted) return;

    if (!_tokens.hasSession) {
      state = const AuthSignedOut();
      return;
    }

    final RefreshOutcome outcome = await _refresh();
    if (!mounted) return;
    if (!outcome.succeeded) {
      state = const AuthSignedOut();
      return;
    }
    // `_refresh` publishes the user when the response carried one. If it did
    // not, the session is still valid and the user has to be fetched, or the
    // app would sit on AuthUnknown and the splash would never resolve.
    if (state is AuthSignedIn) return;
    state = AuthSignedIn(await _loadUser(null));
  }

  // ---------------------------------------------------------------------------
  // Refresh
  // ---------------------------------------------------------------------------

  /// `POST /auth/refresh` on the bare client.
  ///
  /// Refresh tokens are single-use: the API blacklists the presented JTI and
  /// returns a new pair. Both are stored together, or the next refresh fails
  /// with `REFRESH_REVOKED` and the user is logged out for no reason.
  Future<RefreshOutcome> _refresh() async {
    final String? refreshToken = _tokens.refreshToken;
    if (refreshToken == null || refreshToken.isEmpty) {
      return RefreshOutcome.failure;
    }

    try {
      final Response<dynamic> res = await _ref
          .read(bareDioProvider)
          .post<Map<String, dynamic>>(
            '/auth/refresh',
            data: <String, dynamic>{'refreshToken': refreshToken},
          );
      final AuthResult result = AuthResult.fromJson(res.data);
      // Never persist an empty pair: doing so would overwrite a working session
      // with nothing, and `hasSession` would be false from then on.
      if (result.accessToken.isEmpty || result.refreshToken.isEmpty) {
        return RefreshOutcome.failure;
      }
      await _tokens.save(
        access: result.accessToken,
        refresh: result.refreshToken,
      );
      // `POST /auth/refresh` answers with the user too
      // (`ok(res, await authService.refresh(...))`), so a cold start publishes
      // the session here rather than leaving the state unresolved.
      final AppUser? user = result.user;
      if (user != null && mounted) state = AuthSignedIn(user);
      return RefreshOutcome.success(result.accessToken);
    } on DioException {
      return RefreshOutcome.failure;
    } on Object {
      return RefreshOutcome.failure;
    }
  }

  // ---------------------------------------------------------------------------
  // Sign in / up
  // ---------------------------------------------------------------------------

  /// `identifier` is a phone number **or** an email address, exactly as on the
  /// website. The API answers `ACCOUNT_SETUP_REQUIRED` for an invited user who
  /// has never chosen a password, which routes to the setup screen.
  Future<void> signIn({
    required String identifier,
    required String password,
  }) async {
    final AuthResult result = await _api.auth.login(
      identifier: identifier,
      password: password,
    );
    await _tokens.save(
      access: result.accessToken,
      refresh: result.refreshToken,
    );
    state = AuthSignedIn(await _loadUser(result.user));
  }

  Future<void> signInWithGoogle(String accessToken) async {
    final AuthResult result = await _api.auth.loginWithGoogle(
      accessToken: accessToken,
    );
    await _tokens.save(
      access: result.accessToken,
      refresh: result.refreshToken,
    );
    state = AuthSignedIn(await _loadUser(result.user));
  }

  Future<void> register({
    required String firstName,
    required String lastName,
    required String phone,
    required String email,
    required String password,
  }) async {
    final AuthResult result = await _api.auth.register(
      firstName: firstName,
      lastName: lastName,
      phone: phone,
      email: email,
      password: password,
    );
    await _tokens.save(
      access: result.accessToken,
      refresh: result.refreshToken,
    );
    state = AuthSignedIn(await _loadUser(result.user));
  }

  Future<SetupAccountInfo> setupInfo(String token) =>
      _api.auth.setupInfo(token);

  /// Completes an invited account. `GET /auth/setup/:token` first, so a
  /// `SETUP_LINK_USED` (410) is raised before the user types a password.
  Future<void> completeSetup({
    required String token,
    required String newPassword,
  }) async {
    await _api.auth.setupInfo(token);
    final AuthResult result = await _api.auth.completeSetup(
      token: token,
      newPassword: newPassword,
    );
    await _tokens.save(
      access: result.accessToken,
      refresh: result.refreshToken,
    );
    state = AuthSignedIn(await _loadUser(result.user));
  }

  // ---------------------------------------------------------------------------
  // Sign out
  // ---------------------------------------------------------------------------

  /// Best-effort server-side revocation, then clear locally. A failure here is
  /// deliberately swallowed: the user must end up signed out either way, and
  /// the refresh token is about to be deleted locally regardless.
  Future<void> signOut() async {
    final String? refreshToken = _tokens.refreshToken;
    if (refreshToken != null && refreshToken.isNotEmpty) {
      try {
        await _api.auth.logout(refreshToken: refreshToken);
      } on Object {
        // Intentionally ignored.
      }
    }
    await _forceSignOut();
  }

  /// Local-only. Used by the refresh interceptor when the server rejects the
  /// token, and by [signOut].
  Future<void> _forceSignOut() async {
    await _tokens.clear();
    if (mounted) state = const AuthSignedOut();
  }

  // ---------------------------------------------------------------------------
  // Profile
  // ---------------------------------------------------------------------------

  /// Replaces the cached user, e.g. after `PATCH /api/users/:id`.
  void updateUser(AppUser user) {
    if (state is AuthSignedIn) state = AuthSignedIn(user);
  }

  Future<AppUser> _loadUser(AppUser? fromResponse) async {
    if (fromResponse != null && fromResponse.id.isNotEmpty) return fromResponse;
    return _api.auth.me();
  }

  // ---------------------------------------------------------------------------
  // Global error routing
  // ---------------------------------------------------------------------------

  /// `ACCOUNT_INACTIVE` and friends must end the session no matter which screen
  /// hit the error, so this is wired once through the session bridge.
  void _onApiError(Object error) {
    if (error is! ApiException || !error.requiresSignOut) return;
    if (state is AuthSignedOut) return;
    unawaited(
      _tokens.clear().then((_) {
        if (mounted) state = AuthSignedOut(reason: error.code);
      }),
    );
  }
}
