import 'package:freezed_annotation/freezed_annotation.dart';

import '../../domain/entities/gift_card_page.dart';

part 'gift_cards_state.freezed.dart';

/// UI-facing states for the gift cards list screen. `failure` carries only
/// a display message, same reasoning as `LoginState.failure`.
@freezed
sealed class GiftCardsState with _$GiftCardsState {
  const factory GiftCardsState.initial() = GiftCardsInitial;
  const factory GiftCardsState.loading() = GiftCardsLoading;
  const factory GiftCardsState.loaded(GiftCardPage page) = GiftCardsLoaded;
  const factory GiftCardsState.failure(String message) = GiftCardsFailure;
}
