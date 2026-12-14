import 'package:freezed_annotation/freezed_annotation.dart';

import 'gift_card.dart';

part 'gift_card_page.freezed.dart';

/// One page of a merchant's gift cards, as returned by
/// `GET /api/v1/giftcards`. Carries only what the pagination UI needs
/// (`hasNext`/`hasPrevious`, 0-indexed `page`, `totalPages`) plus
/// `totalElements`, the count of gift cards matching the current filter
/// across all pages (shown as the results count). The backend's `size` is
/// not kept: nothing in this feature reads it.
@freezed
sealed class GiftCardPage with _$GiftCardPage {
  const factory GiftCardPage({
    required List<GiftCard> items,
    required int page,
    required int totalPages,
    required int totalElements,
    required bool hasPrevious,
    required bool hasNext,
  }) = _GiftCardPage;
}
