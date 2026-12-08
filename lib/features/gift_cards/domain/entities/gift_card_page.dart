import 'package:freezed_annotation/freezed_annotation.dart';

import 'gift_card.dart';

part 'gift_card_page.freezed.dart';

/// One page of a merchant's gift cards, as returned by
/// `GET /api/v1/giftcards`. Carries only what the pagination UI needs
/// (`hasNext`/`hasPrevious`, 0-indexed `page`, `totalPages`) — not the
/// backend's `size`/`totalElements`, which nothing in this feature reads.
@freezed
sealed class GiftCardPage with _$GiftCardPage {
  const factory GiftCardPage({
    required List<GiftCard> items,
    required int page,
    required int totalPages,
    required bool hasPrevious,
    required bool hasNext,
  }) = _GiftCardPage;
}
