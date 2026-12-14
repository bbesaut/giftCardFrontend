import 'package:dio/dio.dart';
import 'package:fpdart/fpdart.dart';

import '../../../../core/error/failure.dart';
import '../../../../core/network/dio_failure_mapper.dart';
import '../../domain/entities/gift_card.dart';
import '../../domain/entities/gift_card_filter.dart';
import '../../domain/entities/gift_card_page.dart';
import '../../domain/repositories/gift_card_repository.dart';
import '../datasources/gift_card_api_client.dart';
import '../dtos/gift_card_page_dto.dart';
import '../dtos/gift_card_response_dto.dart';

class GiftCardRepositoryImpl implements GiftCardRepository {
  GiftCardRepositoryImpl(this._apiClient);

  final GiftCardApiClient _apiClient;

  @override
  Future<Either<Failure, GiftCardPage>> getMyGiftCards({
    required int page,
    GiftCardFilter filter = GiftCardFilter.empty,
  }) async {
    try {
      final dto = await _apiClient.getMyGiftCards(page: page, filter: filter);
      return Right(_toGiftCardPage(dto));
    } on DioException catch (e) {
      return Left(mapDioExceptionToFailure(e));
    }
  }

  GiftCardPage _toGiftCardPage(GiftCardPageDto dto) {
    return GiftCardPage(
      items: dto.content.map(_toGiftCard).toList(),
      page: dto.page,
      totalPages: dto.totalPages,
      totalElements: dto.totalElements,
      hasPrevious: dto.page > 0,
      hasNext: dto.page < dto.totalPages - 1,
    );
  }

  GiftCard _toGiftCard(GiftCardResponseDto dto) {
    return GiftCard(
      code: dto.giftCardCode,
      amount: dto.balance,
      active: dto.active,
      expirationDate: dto.expirationDate,
      createdAt: dto.createdAt,
    );
  }
}
