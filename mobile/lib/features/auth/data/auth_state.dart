import 'package:flutter/foundation.dart';

import '../../../core/models/user.dart';

/// Session state, mirroring the website's `AuthContext` but as a sealed type
/// so an unauthenticated screen cannot accidentally read a user.
@immutable
sealed class AuthState {
  const AuthState();

  /// True once we know whether a session exists. Splash shows until this is
  /// false, so a returning user never sees the sign-in screen flash.
  bool get isResolved => this is! AuthUnknown;

  /// The signed-in user, or null on every other state. Pattern-match on the
  /// state type instead when you need a non-nullable user.
  AppUser? get user => null;

  bool get isSignedIn => this is AuthSignedIn;

  bool get canBrowse => this is AuthSignedIn ? user!.canBrowse : true;
}

/// Bootstrapping: the token store has not been read yet.
final class AuthUnknown extends AuthState {
  const AuthUnknown();
}

final class AuthSignedOut extends AuthState {
  const AuthSignedOut({this.reason});

  /// Machine-readable reason, e.g. `REFRESH_REVOKED`, so the app can explain
  /// *why* the session ended instead of silently dumping the user at sign-in.
  final String? reason;
}

final class AuthSignedIn extends AuthState {
  const AuthSignedIn(this._user);

  final AppUser _user;

  @override
  AppUser get user => _user;
}
