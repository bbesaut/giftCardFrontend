import 'package:freezed_annotation/freezed_annotation.dart';

part 'gift_card.freezed.dart';

/// A merchant's own gift card, as shown on the "Gift Cards" list screen.
/// Only carries what that screen displays (amount, active status,
/// expiration date) plus `code`, used as a stable widget key — not the full
/// backend record (`createdAt`/`merchantId` are not surfaced here: sorting
/// is already handled server-side, and `merchantId` is always the caller's
/// own merchant on this endpoint).
@freezed
sealed class GiftCard with _$GiftCard {
  const factory GiftCard({
    required String code,
    required double amount,
    required bool active,
    required DateTime expirationDate,
  }) = _GiftCard;
}
