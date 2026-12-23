import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/config/app_config.dart';
import '../../../core/models/enums.dart';
import '../../../core/models/geo.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/network/dio_provider.dart';
import '../../../core/storage/prefs_store.dart';
import '../../auth/data/auth_controller.dart';
import '../../auth/data/auth_state.dart';

/// Theme, language and currency.
///
/// The website keeps these in three separate contexts. In the app they are one
/// controller, because changing the language has to change date and number
/// formatting at the same time — which is how the web app ended up showing
/// English `timeAgo` strings to a French user.
@immutable
class PreferencesState {
  const PreferencesState({
    this.themeMode = ThemeMode.system,
    this.languageCode = 'fr',
    this.currency = AppCurrency.bif,
  });

  final ThemeMode themeMode;

  /// `fr` | `en` | `sw`. The website's default is `fr`, so the app's is too.
  final String languageCode;
  final AppCurrency currency;

  Locale get locale => Locale(languageCode);

  PreferencesState copyWith({
    ThemeMode? themeMode,
    String? languageCode,
    AppCurrency? currency,
  }) => PreferencesState(
    themeMode: themeMode ?? this.themeMode,
    languageCode: languageCode ?? this.languageCode,
    currency: currency ?? this.currency,
  );
}

class PreferencesController extends StateNotifier<PreferencesState> {
  PreferencesController(this._ref) : super(const PreferencesState()) {
    unawaited(_load());
  }

  final Ref _ref;

  PrefsStore get _prefs => _ref.read(prefsStoreProvider);

  Future<void> _load() async {
    if (mounted) {
      state = PreferencesState(
        themeMode: _prefs.readThemeMode(),
        languageCode: _prefs.readLanguage() ?? _deviceLanguage(),
        currency: AppCurrency.parse(_prefs.readCurrency()),
      );
    }
    // The signed-in profile is the source of truth once there is a session, so
    // signing in on a second device carries the preferences across.
    await _applyProfilePreferences();
  }

  /// French unless the device is already in a language we ship.
  String _deviceLanguage() {
    final String code =
        WidgetsBinding.instance.platformDispatcher.locale.languageCode;
    return const <String>['en', 'fr', 'sw'].contains(code) ? code : 'fr';
  }

  Future<void> _applyProfilePreferences() async {
    final AuthState auth = _ref.read(authControllerProvider);
    if (auth is! AuthSignedIn) return;
    final String lang = auth.user.preferredLanguage;
    if (lang.isNotEmpty && lang != state.languageCode) {
      await setLanguage(lang, persistToProfile: false);
    }
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    if (mode == state.themeMode) return;
    state = state.copyWith(themeMode: mode);
    await _prefs.writeThemeMode(mode);
  }

  Future<void> setLanguage(String code, {bool persistToProfile = true}) async {
    if (code == state.languageCode) return;
    state = state.copyWith(languageCode: code);
    await _prefs.writeLanguage(code);
    if (!persistToProfile) return;

    final AuthState auth = _ref.read(authControllerProvider);
    if (auth is! AuthSignedIn) return;
    unawaited(
      _ref
          .read(apiClientProvider)
          .users
          .update(auth.user.id, preferredLanguage: code)
          // A failed profile sync must not block the language switch; the local
          // preference is already applied and wins on next launch.
          .then<void>((_) {})
          .catchError((Object _) {}),
    );
  }

  Future<void> setCurrency(AppCurrency value) async {
    if (value == state.currency) return;
    state = state.copyWith(currency: value);
    await _prefs.writeCurrency(value.code);

    // Also write to the profile, so signing in on another device carries the
    // chosen currency across the same way the language does.
    final AuthState auth = _ref.read(authControllerProvider);
    if (auth is! AuthSignedIn) return;
    unawaited(
      _ref
          .read(apiClientProvider)
          .users
          .update(auth.user.id, preferredCurrency: value.code)
          .then<void>((_) {})
          .catchError((Object _) {}),
    );
  }

  /// Wipes the local search history. Paired with the image cache so
  /// `Settings > Storage` reclaims everything the app holds on the device.
  Future<void> clearSearchHistory() => _prefs.clearSearchHistory();
}

final StateNotifierProvider<PreferencesController, PreferencesState>
preferencesProvider =
    StateNotifierProvider<PreferencesController, PreferencesState>(
      PreferencesController.new,
    );

/// BIF per USD, used to convert prices into the user's chosen currency.
///
/// Falls back to [AppConfig.fallbackUsdToBif] — the same constant the website
/// ships — so a price always renders, even with no network.
@immutable
class ExchangeRate {
  const ExchangeRate(this.usdToBif);

  final double usdToBif;

  static const ExchangeRate fallback = ExchangeRate(AppConfig.fallbackUsdToBif);
}

final FutureProvider<ExchangeRate> exchangeRateProvider =
    FutureProvider<ExchangeRate>((Ref ref) async {
      try {
        final ExchangeRates rates = await ref
            .read(apiClientProvider)
            .geo
            .exchangeRates();
        if (rates.usdToBif <= 0) return ExchangeRate.fallback;
        return ExchangeRate(rates.usdToBif);
      } on ApiException {
        return ExchangeRate.fallback;
      } on Object {
        return ExchangeRate.fallback;
      }
    });

/// Whether the device currently has a network path.
///
/// `hasPath` on connectivity_plus 6 reports the *interface* state, not whether
/// the internet actually works, so this is used for the offline banner only —
/// never to decide whether a request will succeed.
final StreamProvider<bool> isOfflineProvider = StreamProvider<bool>((
  Ref ref,
) async* {
  final Connectivity connectivity = Connectivity();
  try {
    final List<ConnectivityResult> initial = await connectivity
        .checkConnectivity();
    yield initial.isEmpty ||
        initial.every((ConnectivityResult r) => r == ConnectivityResult.none);
  } on Object {
    yield false;
  }
  yield* connectivity.onConnectivityChanged.map(
    (List<ConnectivityResult> results) =>
        results.isEmpty ||
        results.every((ConnectivityResult r) => r == ConnectivityResult.none),
  );
});
