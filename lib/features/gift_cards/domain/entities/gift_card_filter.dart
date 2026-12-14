import 'package:freezed_annotation/freezed_annotation.dart';

part 'gift_card_filter.freezed.dart';

/// Criteria narrowing the merchant's gift card list. A `null` field means
/// "no constraint on this criterion".
///
/// Dates are [DateTime] (not a dedicated date type) because that is what the
/// date picker produces, but only the calendar day is meaningful: the data
/// layer formats them as `yyyy-MM-dd`, which the backend treats as inclusive.
///
/// This entity is a plain value holder and does not normalize anything. A
/// blank or whitespace-only [code] is trimmed to `null` by the Cubit, which
/// owns the filter state, so there is a single place deciding what "no code
/// filter" means.
@freezed
sealed class GiftCardFilter with _$GiftCardFilter {
  const GiftCardFilter._();

  const factory GiftCardFilter({
    /// Partial, case-insensitive match on the gift card code.
    String? code,

    /// `true` = active only, `false` = inactive only, `null` = both.
    bool? active,

    /// Lower bound (inclusive) on the creation day.
    DateTime? createdAfter,

    /// Upper bound (inclusive) on the creation day.
    DateTime? createdBefore,
  }) = _GiftCardFilter;

  /// The filter that matches every gift card.
  static const GiftCardFilter empty = GiftCardFilter();

  /// Whether no criterion is set.
  bool get isEmpty =>
      code == null &&
      active == null &&
      createdAfter == null &&
      createdBefore == null;
}
