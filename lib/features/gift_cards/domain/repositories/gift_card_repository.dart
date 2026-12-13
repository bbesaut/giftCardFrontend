import 'package:fpdart/fpdart.dart';

import '../../../../core/error/failure.dart';
import '../entities/gift_card_filter.dart';
import '../entities/gift_card_page.dart';

/// Port the data layer implements and the presentation layer depends on.
abstract interface class GiftCardRepository {
  /// One page of the caller's own gift cards (`GET /api/v1/giftcards`),
  /// newest first, restricted to those matching [filter] (every gift card
  /// when it is [GiftCardFilter.empty]). [page] is 0-indexed, matching the
  /// backend's convention.
  Future<Either<Failure, GiftCardPage>> getMyGiftCards({
    required int page,
    GiftCardFilter filter = GiftCardFilter.empty,
  });
}
