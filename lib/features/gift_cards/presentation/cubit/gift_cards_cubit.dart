import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/entities/gift_card_filter.dart';
import '../../domain/repositories/gift_card_repository.dart';
import 'gift_cards_state.dart';

/// Owns the gift cards list: the current page and the current filter are the
/// single source of truth here, widgets only render state and forward events.
class GiftCardsCubit extends Cubit<GiftCardsState> {
  GiftCardsCubit(this._repository) : super(const GiftCardsState.initial());

  /// How long the code field must stay untouched before a request is sent.
  static const Duration codeDebounce = Duration(milliseconds: 400);

  final GiftCardRepository _repository;

  Timer? _codeDebounce;

  /// Page and filter of the latest request, kept to retry exactly that one.
  int _page = 0;
  GiftCardFilter _filter = GiftCardFilter.empty;

  /// Incremented on every request; a response whose id is no longer the
  /// latest is stale and dropped.
  int _requestId = 0;

  /// Loads one page of the caller's own gift cards with the current filter.
  /// [page] is 0-indexed, matching the backend's convention - the UI converts
  /// to/from the 1-indexed page numbers it displays.
  Future<void> loadPage(int page) => _load(page, _filter);

  /// Filters by (partial) code, after [codeDebounce] without a new call.
  /// Blank input means "no code filter". Always restarts from page 0.
  void setCode(String code) {
    _codeDebounce?.cancel();
    final trimmed = code.trim();
    final normalized = trimmed.isEmpty ? null : trimmed;
    if (normalized == _filter.code) return;
    _codeDebounce = Timer(codeDebounce, () {
      // Re-read _filter: another criterion may have changed during the wait.
      _load(0, _filter.copyWith(code: normalized));
    });
  }

  /// `true` = active only, `false` = inactive only, `null` = both.
  Future<void> setActive(bool? active) {
    return _load(0, _filter.copyWith(active: active));
  }

  /// Both bounds are inclusive; passing neither clears the date range.
  Future<void> setDateRange({DateTime? createdAfter, DateTime? createdBefore}) {
    return _load(
      0,
      _filter.copyWith(
        createdAfter: createdAfter,
        createdBefore: createdBefore,
      ),
    );
  }

  /// Drops every criterion at once. No request when nothing was filtered.
  Future<void> clearFilters() async {
    _codeDebounce?.cancel();
    if (_filter.isEmpty) return;
    await _load(0, GiftCardFilter.empty);
  }

  /// Replays the latest request (same page, same filter), typically after a
  /// failure.
  Future<void> retry() => _load(_page, _filter);

  Future<void> _load(int page, GiftCardFilter filter) async {
    final requestId = ++_requestId;
    _page = page;
    _filter = filter;
    emit(GiftCardsState.loading(filter: filter));

    final result = await _repository.getMyGiftCards(page: page, filter: filter);

    if (requestId != _requestId || isClosed) return;
    result.match(
      (failure) =>
          emit(GiftCardsState.failure(failure.message, filter: filter)),
      (loadedPage) => emit(GiftCardsState.loaded(loadedPage, filter)),
    );
  }

  @override
  Future<void> close() {
    _codeDebounce?.cancel();
    return super.close();
  }
}
