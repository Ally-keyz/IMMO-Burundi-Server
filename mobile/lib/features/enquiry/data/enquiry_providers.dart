import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/models/paginated.dart';
import '../../../core/models/transaction.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/api_exception.dart';

/// `GET /api/enquiries` — everything this user has sent, newest first.
final FutureProvider<Paginated<Enquiry>> myEnquiriesProvider =
    FutureProvider<Paginated<Enquiry>>(
      (Ref ref) => ref.read(apiClientProvider).enquiries.mine(pageSize: 50),
    );

/// `GET /api/rental-applications/my`.
final FutureProvider<Paginated<RentalApplication>> myApplicationsProvider =
    FutureProvider<Paginated<RentalApplication>>(
      (Ref ref) =>
          ref.read(apiClientProvider).rentalApplications.mine(pageSize: 50),
    );

/// Submitting an enquiry, and withdrawing an application.
///
/// Both are one-shot mutations whose only job is to report busy/failure and then
/// refresh the list behind them, so one controller covers the whole feature
/// rather than one class per button.
class TransactionController extends StateNotifier<AsyncValue<void>> {
  TransactionController(this._ref) : super(const AsyncValue<void>.data(null));

  final Ref _ref;

  bool get busy => state.isLoading;

  Future<bool> sendEnquiry({
    required String propertyId,
    required String subject,
    required String message,
  }) async {
    if (state.isLoading) return false;
    state = const AsyncValue<void>.loading();
    try {
      await _ref
          .read(apiClientProvider)
          .enquiries
          .create(propertyId: propertyId, subject: subject, message: message);
      _ref.invalidate(myEnquiriesProvider);
      state = const AsyncValue<void>.data(null);
      return true;
    } on Object catch (e, s) {
      state = AsyncValue<void>.error(e, s);
      return false;
    }
  }

  Future<bool> applyToRent({
    required String propertyId,
    required String fullName,
    required String phone,
    required String email,
    required String address,
    required int totalOccupants,
    required int numberOfChildren,
    required String occupation,
    required bool advanceAvailable,
    required DateTime moveInDate,
  }) async {
    if (state.isLoading) return false;
    state = const AsyncValue<void>.loading();
    try {
      await _ref
          .read(apiClientProvider)
          .rentalApplications
          .create(
            propertyId: propertyId,
            fullName: fullName,
            phone: phone,
            email: email,
            address: address,
            totalOccupants: totalOccupants,
            numberOfChildren: numberOfChildren,
            occupation: occupation,
            advanceAvailable: advanceAvailable,
            moveInDate: moveInDate,
          );
      _ref.invalidate(myApplicationsProvider);
      state = const AsyncValue<void>.data(null);
      return true;
    } on Object catch (e, s) {
      state = AsyncValue<void>.error(e, s);
      return false;
    }
  }

  Future<bool> withdraw(String applicationId) async {
    if (state.isLoading) return false;
    state = const AsyncValue<void>.loading();
    try {
      await _ref
          .read(apiClientProvider)
          .rentalApplications
          .withdraw(applicationId);
      _ref.invalidate(myApplicationsProvider);
      state = const AsyncValue<void>.data(null);
      return true;
    } on Object catch (e, s) {
      state = AsyncValue<void>.error(e, s);
      return false;
    }
  }

  /// Clears a failure so the next attempt does not render a stale error over a
  /// form the user has already corrected.
  void reset() {
    if (state.hasError) state = const AsyncValue<void>.data(null);
  }
}

final StateNotifierProvider<TransactionController, AsyncValue<void>>
transactionControllerProvider =
    StateNotifierProvider<TransactionController, AsyncValue<void>>(
      TransactionController.new,
    );

/// The message to show for a failed transaction.
///
/// `Object.toString()` on a non-API failure prints `Exception: ...` and whatever
/// else was thrown, which has no business being on screen. Anything that is not
/// a structured [ApiException] is therefore reported generically.
String transactionErrorMessage(Object? error, String fallback) =>
    switch (error) {
      final ApiException api => api.message,
      null => fallback,
      _ => fallback,
    };
