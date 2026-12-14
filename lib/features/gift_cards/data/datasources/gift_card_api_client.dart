import 'package:dio/dio.dart';

import '../../domain/entities/gift_card_filter.dart';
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
  ///
  /// [filter] criteria are sent as query parameters only when set, so
  /// [GiftCardFilter.empty] produces exactly the unfiltered request:
  /// - `code`: trimmed, omitted when blank
  /// - `active`: sent as a bool, `false` included
  /// - `createdAfter` / `createdBefore`: `yyyy-MM-dd`, time of day ignored
  Future<GiftCardPageDto> getMyGiftCards({
    required int page,
    GiftCardFilter filter = GiftCardFilter.empty,
  }) async {
    final code = filter.code?.trim();
    final createdAfter = filter.createdAfter;
    final createdBefore = filter.createdBefore;

    final response = await _dio.get<Map<String, dynamic>>(
      '/api/v1/giftcards',
      queryParameters: {
        'page': page,
        'size': _pageSize,
        'sortBy': 'CREATED_AT',
        'sortDirection': 'DESC',
        if (code != null && code.isNotEmpty) 'code': code,
        if (filter.active != null) 'active': filter.active,
        if (createdAfter != null) 'createdAfter': _formatDay(createdAfter),
        if (createdBefore != null) 'createdBefore': _formatDay(createdBefore),
      },
    );
    return GiftCardPageDto.fromJson(response.data!);
  }

  /// `yyyy-MM-dd` of the calendar day, zero-padded, time of day dropped.
  static String _formatDay(DateTime date) {
    final month = date.month.toString().padLeft(2, '0');
    final day = date.day.toString().padLeft(2, '0');
    return '${date.year.toString().padLeft(4, '0')}-$month-$day';
  }
}
