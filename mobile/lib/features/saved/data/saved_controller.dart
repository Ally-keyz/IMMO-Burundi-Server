import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/models/paginated.dart';
import '../../../core/models/property.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/endpoints/properties_api.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../auth/data/auth_controller.dart';

/// Favourites.
///
/// The API's favourites list (`GET /api/favorites`) is the source of truth; the
/// local set only exists so the heart on a card can flip instantly and stay
/// correct when the request fails. Ids are therefore never removed locally on
/// failure — that is what left the website showing hearts that disagreed with
/// the Saved tab.
class SavedState {
  const SavedState({
    this.ids = const <String>{},
    this.items = const <PropertySummary>[],
    this.loading = false,
    this.loadingMore = false,
    this.done = false,
    this.error,
  });

  final Set<String> ids;
  final List<PropertySummary> items;
  final bool loading;
  final bool loadingMore;
  final bool done;
  final Object? error;

  bool contains(String propertyId) => ids.contains(propertyId);

  SavedState copyWith({
    Set<String>? ids,
    List<PropertySummary>? items,
    bool? loading,
    bool? loadingMore,
    bool? done,
    Object? error,
    bool clearError = false,
  }) => SavedState(
    ids: ids ?? this.ids,
    items: items ?? this.items,
    loading: loading ?? this.loading,
    loadingMore: loadingMore ?? this.loadingMore,
    done: done ?? this.done,
    error: clearError ? null : error ?? this.error,
  );
}

class SavedController extends StateNotifier<SavedState> {
  SavedController(this._ref) : super(const SavedState()) {
    if (_ref.read(authControllerProvider).isSignedIn) refresh();
  }

  final Ref _ref;

  /// The API's page size. `loadMore` derives the next page number from the item
  /// count, so this has to be the one place it is written down.
  static const int pageSize = 20;

  FavoritesApi get _api => _ref.read(apiClientProvider).favorites;

  /// Toggles a favourite, or reports that a session is required.
  ///
  /// Returns true when the heart changed, so the caller can show a message.
  Future<bool> toggle(String propertyId) async {
    if (!_ref.read(authControllerProvider).isSignedIn) return false;

    final bool wasSaved = state.contains(propertyId);
    // Optimistic: flip the heart now, reconcile after.
    final Set<String> next = <String>{...state.ids};
    if (wasSaved) {
      next.remove(propertyId);
    } else {
      next.add(propertyId);
    }
    state = state.copyWith(ids: next, clearError: true);

    try {
      if (wasSaved) {
        await _api.remove(propertyId);
      } else {
        await _api.add(propertyId);
      }
      // Signing out, or leaving the tab, disposes this controller while the write
      // is still in flight — so every post-await write is guarded.
      if (!mounted) return true;
      if (wasSaved) {
        state = state.copyWith(
          items: state.items
              .where((PropertySummary p) => p.id != propertyId)
              .toList(growable: false),
        );
      }
      return true;
    } on Object catch (e) {
      if (!mounted) return false;
      // Revert: the server is the source of truth.
      state = state.copyWith(ids: <String>{...state.ids}, error: e);
      final Set<String> reverted = <String>{...state.ids};
      if (wasSaved) {
        reverted.add(propertyId);
      } else {
        reverted.remove(propertyId);
      }
      state = state.copyWith(ids: reverted);
      return false;
    }
  }

  Future<void> refresh() async {
    if (!_ref.read(authControllerProvider).isSignedIn) return;
    state = state.copyWith(loading: true, clearError: true);
    try {
      final Paginated<PropertySummary> page = await _api.list(
        page: 1,
        pageSize: pageSize,
      );
      if (!mounted) return;
      state = state.copyWith(
        ids: page.items.map((PropertySummary p) => p.id).toSet(),
        items: page.items,
        loading: false,
        done: page.meta.page >= page.meta.totalPages,
      );
    } on Object catch (e) {
      if (!mounted) return;
      state = state.copyWith(loading: false, error: e);
    }
  }

  Future<void> loadMore() async {
    if (state.loadingMore || state.done) return;
    state = state.copyWith(loadingMore: true);
    try {
      final Paginated<PropertySummary> page = await _api.list(
        page: state.items.length ~/ pageSize + 1,
        pageSize: pageSize,
      );
      if (!mounted) return;
      state = state.copyWith(
        items: <PropertySummary>[...state.items, ...page.items],
        loadingMore: false,
        done: page.items.isEmpty || page.meta.page >= page.meta.totalPages,
      );
    } on Object catch (e) {
      if (!mounted) return;
      // Keep what is already on screen: a failed page should not blank the list.
      state = state.copyWith(loadingMore: false, error: e);
    }
  }

  /// Replaces one item in place, so returning from a detail screen updates the
  /// card's heart without refetching the whole page.
  void applyIsFavorite(String propertyId, bool isFavorite) {
    final Set<String> ids = <String>{...state.ids};
    if (isFavorite) {
      ids.add(propertyId);
    } else {
      ids.remove(propertyId);
      state = state.copyWith(
        items: state.items
            .where((PropertySummary p) => p.id != propertyId)
            .toList(growable: false),
      );
    }
    state = state.copyWith(ids: ids);
  }
}

final StateNotifierProvider<SavedController, SavedState> savedProvider =
    StateNotifierProvider<SavedController, SavedState>(SavedController.new);

/// The heart on a card and in the detail header.
class SaveButton extends ConsumerStatefulWidget {
  const SaveButton({
    required this.propertyId,
    required this.isFavorite,
    super.key,
    this.onChanged,
    this.onRequireSignIn,
  });

  final String propertyId;
  final bool isFavorite;
  final ValueChanged<bool>? onChanged;
  final VoidCallback? onRequireSignIn;

  @override
  ConsumerState<SaveButton> createState() => _SaveButtonState();
}

class _SaveButtonState extends ConsumerState<SaveButton> {
  late bool _saved = widget.isFavorite;
  bool _busy = false;

  @override
  void didUpdateWidget(SaveButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.isFavorite != widget.isFavorite) {
      _saved = widget.isFavorite;
    }
  }

  Future<void> _toggle() async {
    if (_busy) return;
    if (!ref.read(authControllerProvider).isSignedIn) {
      widget.onRequireSignIn?.call();
      return;
    }
    setState(() {
      _busy = true;
      _saved = !_saved;
    });
    final bool ok = await ref
        .read(savedProvider.notifier)
        .toggle(widget.propertyId);
    if (!mounted) return;
    setState(() => _busy = false);
    if (ok) {
      widget.onChanged?.call(_saved);
    } else {
      // The controller reverted, so mirror it back.
      setState(
        () => _saved = ref.read(savedProvider).contains(widget.propertyId),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    // The icon alone is not a name. A filled heart and an outlined heart differ
    // visually but a screen reader can only say "button", so the state has to be
    // in the label or a user has no way to tell saved from unsaved.
    return Semantics(
      button: true,
      enabled: !_busy,
      label: _saved ? l10n.savedRemove : l10n.savedAdd,
      child: ExcludeSemantics(
        child: Material(
          color: Colors.black.withValues(alpha: 0.35),
          shape: const CircleBorder(),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: _busy ? null : _toggle,
            child: Padding(
              padding: const EdgeInsets.all(8),
              child: Icon(
                _saved ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                size: 18,
                color: _saved ? const Color(0xFFFF4D4D) : Colors.white,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
