import 'package:freezed_annotation/freezed_annotation.dart';

import '../../domain/entities/gift_card_filter.dart';
import '../../domain/entities/gift_card_page.dart';

part 'gift_cards_state.freezed.dart';

/// UI-facing states for the gift cards list screen. `failure` carries only
/// a display message, same reasoning as `LoginState.failure`.
///
/// `loading`, `loaded` and `failure` all carry the [GiftCardFilter] of the
/// request they belong to, so the filter bar keeps showing the active
/// criteria while a reload is in flight or after it failed.
@freezed
sealed class GiftCardsState with _$GiftCardsState {
  const factory GiftCardsState.initial() = GiftCardsInitial;
  const factory GiftCardsState.loading({
    @Default(GiftCardFilter.empty) GiftCardFilter filter,
  }) = GiftCardsLoading;
  const factory GiftCardsState.loaded(
    GiftCardPage page,
    GiftCardFilter filter,
  ) = GiftCardsLoaded;
  const factory GiftCardsState.failure(
    String message, {
    @Default(GiftCardFilter.empty) GiftCardFilter filter,
  }) = GiftCardsFailure;
}

extension GiftCardsStateFilter on GiftCardsState {
  /// The filter the screen should display, whatever the state: nothing has
  /// been requested yet in `initial`, hence no criterion.
  GiftCardFilter get currentFilter => switch (this) {
    GiftCardsInitial() => GiftCardFilter.empty,
    GiftCardsLoading(:final filter) => filter,
    GiftCardsLoaded(:final filter) => filter,
    GiftCardsFailure(:final filter) => filter,
  };
}
