import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gift_card_front/features/gift_cards/data/datasources/gift_card_api_client.dart';
import 'package:gift_card_front/features/gift_cards/domain/entities/gift_card_filter.dart';
import 'package:mocktail/mocktail.dart';

class _MockDio extends Mock implements Dio {}

Map<String, dynamic> _pageJson({int totalElements = 0}) => {
  'content': <Map<String, dynamic>>[],
  'page': 0,
  'size': 20,
  'totalElements': totalElements,
  'totalPages': 0,
};

void main() {
  late _MockDio dio;
  late GiftCardApiClient client;

  setUp(() {
    dio = _MockDio();
    client = GiftCardApiClient(dio);
  });

  void stubResponse(Map<String, dynamic> data) {
    final requestOptions = RequestOptions(path: '/api/v1/giftcards');
    when(
      () => dio.get<Map<String, dynamic>>(
        any(),
        queryParameters: any(named: 'queryParameters'),
      ),
    ).thenAnswer(
      (_) async =>
          Response(requestOptions: requestOptions, statusCode: 200, data: data),
    );
  }

  /// Runs the call and returns the query parameters Dio was given.
  Future<Map<String, dynamic>> sentParams({
    int page = 0,
    GiftCardFilter? filter,
  }) async {
    stubResponse(_pageJson());
    if (filter == null) {
      await client.getMyGiftCards(page: page);
    } else {
      await client.getMyGiftCards(page: page, filter: filter);
    }
    final captured = verify(
      () => dio.get<Map<String, dynamic>>(
        '/api/v1/giftcards',
        queryParameters: captureAny(named: 'queryParameters'),
      ),
    ).captured;
    return captured.single as Map<String, dynamic>;
  }

  const sortParams = {
    'page': 0,
    'size': 20,
    'sortBy': 'CREATED_AT',
    'sortDirection': 'DESC',
  };

  test('getMyGiftCards gets /api/v1/giftcards sorted newest first and parses the response', () async {
    final requestOptions = RequestOptions(path: '/api/v1/giftcards');
    when(
      () => dio.get<Map<String, dynamic>>(
        '/api/v1/giftcards',
        queryParameters: {
          'page': 0,
          'size': 20,
          'sortBy': 'CREATED_AT',
          'sortDirection': 'DESC',
        },
      ),
    ).thenAnswer(
      (_) async => Response(
        requestOptions: requestOptions,
        statusCode: 200,
        data: {
          'content': [
            {
              'giftCardCode': 'GC-FINOVAGO-DEMO-001',
              'balance': 100.0,
              'active': true,
              'expirationDate': '2025-12-31',
              'createdAt': '2025-01-15T10:30:00Z',
            },
          ],
          'page': 0,
          'size': 20,
          'totalElements': 1,
          'totalPages': 1,
        },
      ),
    );

    final dto = await client.getMyGiftCards(page: 0);

    expect(dto.content.single.giftCardCode, 'GC-FINOVAGO-DEMO-001');
    expect(dto.totalPages, 1);
  });

  test('getMyGiftCards lets a DioException propagate unchanged for the repository to map', () async {
    final requestOptions = RequestOptions(path: '/api/v1/giftcards');
    when(
      () => dio.get<Map<String, dynamic>>(
        any(),
        queryParameters: any(named: 'queryParameters'),
      ),
    ).thenThrow(
      DioException(
        requestOptions: requestOptions,
        response: Response(requestOptions: requestOptions, statusCode: 401),
      ),
    );

    await expectLater(
      client.getMyGiftCards(page: 0),
      throwsA(isA<DioException>()),
    );
  });

  test('an empty filter sends only the page, size and sort params', () async {
    final params = await sentParams(filter: GiftCardFilter.empty);

    expect(params, sortParams);
  });

  test('sends the code when set', () async {
    final params = await sentParams(filter: const GiftCardFilter(code: 'abc'));

    expect(params, {...sortParams, 'code': 'abc'});
  });

  test('omits a blank code', () async {
    final params = await sentParams(filter: const GiftCardFilter(code: '   '));

    expect(params.containsKey('code'), isFalse);
  });

  test('trims the code before sending it', () async {
    final params = await sentParams(
      filter: const GiftCardFilter(code: '  abc  '),
    );

    expect(params['code'], 'abc');
  });

  test('sends active=true when the filter is active', () async {
    final params = await sentParams(filter: const GiftCardFilter(active: true));

    expect(params['active'], true);
  });

  test('sends active=false instead of dropping it as falsy', () async {
    final params = await sentParams(
      filter: const GiftCardFilter(active: false),
    );

    expect(params.containsKey('active'), isTrue);
    expect(params['active'], false);
  });

  test('omits active when it is null', () async {
    final params = await sentParams(filter: const GiftCardFilter(code: 'abc'));

    expect(params.containsKey('active'), isFalse);
  });

  test('formats dates as yyyy-MM-dd and ignores the time of day', () async {
    final params = await sentParams(
      filter: GiftCardFilter(
        createdAfter: DateTime(2026, 3, 15, 23, 59, 59),
        createdBefore: DateTime(2026, 4, 20, 8, 30),
      ),
    );

    expect(params['createdAfter'], '2026-03-15');
    expect(params['createdBefore'], '2026-04-20');
  });

  test('sends only createdAfter when createdBefore is null', () async {
    final params = await sentParams(
      filter: GiftCardFilter(createdAfter: DateTime(2026, 3, 15)),
    );

    expect(params['createdAfter'], '2026-03-15');
    expect(params.containsKey('createdBefore'), isFalse);
  });

  test('sends only createdBefore when createdAfter is null', () async {
    final params = await sentParams(
      filter: GiftCardFilter(createdBefore: DateTime(2026, 4, 20)),
    );

    expect(params['createdBefore'], '2026-04-20');
    expect(params.containsKey('createdAfter'), isFalse);
  });

  test('zero-pads single-digit months and days in dates', () async {
    final params = await sentParams(
      filter: GiftCardFilter(createdAfter: DateTime(2026, 3, 5)),
    );

    expect(params['createdAfter'], '2026-03-05');
  });

  test(
    'keeps sortBy=CREATED_AT and sortDirection=DESC when a filter is set',
    () async {
      final params = await sentParams(
        filter: GiftCardFilter(
          code: 'abc',
          active: true,
          createdAfter: DateTime(2026, 3, 1),
        ),
      );

      expect(params['sortBy'], 'CREATED_AT');
      expect(params['sortDirection'], 'DESC');
      expect(params['size'], 20);
    },
  );

  test('sends the requested page together with the filter', () async {
    final params = await sentParams(
      page: 3,
      filter: const GiftCardFilter(code: 'abc'),
    );

    expect(params['page'], 3);
    expect(params['code'], 'abc');
  });

  test('parses totalElements from the response', () async {
    stubResponse(_pageJson(totalElements: 42));

    final dto = await client.getMyGiftCards(
      page: 0,
      filter: const GiftCardFilter(code: 'abc'),
    );

    expect(dto.totalElements, 42);
  });
}
