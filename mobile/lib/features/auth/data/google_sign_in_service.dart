import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_sign_in/google_sign_in.dart';

/// Wraps the native Google Sign-In plugin so auth screens never touch the
/// platform channel directly, and a widget test can substitute a fake.
///
/// The API's `POST /auth/google` verifies an OAuth **access token** (it calls
/// Google's `tokeninfo` endpoint server-side), which is what the plugin's
/// authorization client returns for the `email`/`profile` scopes.
///
/// Platform setup this plugin needs before the flow can succeed on a device:
///  * Android — a `google-services.json` (or `GoogleSignIn.instance.initialize`
///    with explicit client ids) whose OAuth client matches the API's
///    `GOOGLE_CLIENT_ID`;
///  * iOS — `GIDClientID` in `Info.plist` plus the reversed-client-id URL
///    scheme.
/// Until those exist the flow throws, and the screens show the generic error
/// banner instead of hanging.
final Provider<GoogleSignInService> googleSignInServiceProvider =
    Provider<GoogleSignInService>((Ref ref) => const GoogleSignInService());

class GoogleSignInCancelled implements Exception {
  const GoogleSignInCancelled();
}

class GoogleSignInService {
  const GoogleSignInService();

  static const List<String> _scopes = <String>['email', 'profile'];

  /// Runs the native account picker and returns the OAuth access token the
  /// API expects. Throws [GoogleSignInCancelled] when the user backs out —
  /// the caller treats that as a no-op, not an error.
  Future<String> acquireAccessToken() async {
    try {
      await GoogleSignIn.instance.initialize();
      final GoogleSignInAccount account = await GoogleSignIn.instance
          .authenticate();
      final GoogleSignInClientAuthorization? authorization = await account
          .authorizationClient
          .authorizationForScopes(_scopes);
      final String? token = authorization?.accessToken;
      if (token == null || token.isEmpty) {
        throw const GoogleSignInUnavailable();
      }
      return token;
    } on GoogleSignInException catch (e) {
      if (e.code == GoogleSignInExceptionCode.canceled) {
        throw const GoogleSignInCancelled();
      }
      throw const GoogleSignInUnavailable();
    } on Object {
      // Missing plugin (tests) or missing native configuration.
      throw const GoogleSignInUnavailable();
    }
  }
}

/// The plugin is present but the flow could not produce a token.
class GoogleSignInUnavailable implements Exception {
  const GoogleSignInUnavailable();
}
