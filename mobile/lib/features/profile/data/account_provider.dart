import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/models/property.dart';
import '../../../core/network/api_client.dart';
import '../../auth/data/auth_controller.dart';

/// The three numbers on the `You` tab.
///
/// Each is a `pageSize: 1` request so only the envelope's `meta.total` is
/// fetched - the app never downloads a page of enquiries or favourites just to
/// count them.
@immutable
class AccountSummary {
  const AccountSummary({this.views = 0, this.enquiries = 0, this.saved = 0});

  final int views;
  final int enquiries;
  final int saved;
}

final FutureProvider<AccountSummary> accountSummaryProvider =
    FutureProvider<AccountSummary>((Ref ref) async {
      if (!ref.read(authControllerProvider).isSignedIn) {
        return const AccountSummary();
      }

      final ApiClient api = ref.read(apiClientProvider);

      // Recently viewed is a short list rather than a paginated total, so its
      // length is the only number the API offers.
      final List<PropertySummary> views = await api.users.recentViews(
        limit: 100,
      );
      final int enquiries = (await api.enquiries.mine(pageSize: 1)).meta.total;
      final int saved = (await api.favorites.list(pageSize: 1)).meta.total;

      return AccountSummary(
        views: views.length,
        enquiries: enquiries,
        saved: saved,
      );
    });
