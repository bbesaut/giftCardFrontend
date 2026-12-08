import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gift_card_front/features/gift_cards/data/datasources/gift_card_api_client.dart';
import 'package:mocktail/mocktail.dart';

class _MockDio extends Mock implements Dio {}

void main() {
  late _MockDio dio;
  late GiftCardApiClient client;

  setUp(() {
    dio = _MockDio();
    client = GiftCardApiClient(dio);
  });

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
}
