import 'package:dio/dio.dart';

import '../dtos/gift_card_page_dto.dart';

/// Thin wrapper around Dio: raw HTTP, zero business logic, zero error
/// mapping. Lets [DioException] propagate — the repository maps it to a
/// `Failure`.
class GiftCardApiClient {
  GiftCardApiClient(this._dio);

  final Dio _dio;

  /// Page size is fixed: this feature has no page-size selector, so there's
  /// no reason to make it a parameter yet.
  static const int _pageSize = 20;

  /// One page of the caller's own gift cards, newest first
  /// (`sortBy=CREATED_AT&sortDirection=DESC`). [page] is 0-indexed, matching
  /// the backend's convention.
  Future<GiftCardPageDto> getMyGiftCards({required int page}) async {
    final response = await _dio.get<Map<String, dynamic>>(
      '/api/v1/giftcards',
      queryParameters: {
        'page': page,
        'size': _pageSize,
        'sortBy': 'CREATED_AT',
        'sortDirection': 'DESC',
      },
    );
    return GiftCardPageDto.fromJson(response.data!);
  }
}
