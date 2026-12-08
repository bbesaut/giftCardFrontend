import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gift_card_front/core/error/failure.dart';
import 'package:gift_card_front/features/gift_cards/data/datasources/gift_card_api_client.dart';
import 'package:gift_card_front/features/gift_cards/data/dtos/gift_card_page_dto.dart';
import 'package:gift_card_front/features/gift_cards/data/dtos/gift_card_response_dto.dart';
import 'package:gift_card_front/features/gift_cards/data/repositories/gift_card_repository_impl.dart';
import 'package:mocktail/mocktail.dart';

class _MockGiftCardApiClient extends Mock implements GiftCardApiClient {}

void main() {
  late _MockGiftCardApiClient apiClient;
  late GiftCardRepositoryImpl repository;

  setUp(() {
    apiClient = _MockGiftCardApiClient();
    repository = GiftCardRepositoryImpl(apiClient);
  });

  test(
    'on success, maps the DTO page to a GiftCardPage with its items',
    () async {
      when(() => apiClient.getMyGiftCards(page: 0)).thenAnswer(
        (_) async => GiftCardPageDto(
          content: [
            GiftCardResponseDto(
              giftCardCode: 'GC-FINOVAGO-DEMO-001',
              balance: 100.0,
              active: true,
              expirationDate: DateTime(2025, 12, 31),
              createdAt: DateTime(2025, 1, 15),
            ),
          ],
          page: 0,
          totalPages: 3,
        ),
      );

      final result = await repository.getMyGiftCards(page: 0);

      final page = result.getRight().toNullable();
      expect(page?.items.single.code, 'GC-FINOVAGO-DEMO-001');
      expect(page?.items.single.amount, 100.0);
      expect(page?.items.single.active, isTrue);
      expect(page?.items.single.expirationDate, DateTime(2025, 12, 31));
      expect(page?.items.single.createdAt, DateTime(2025, 1, 15));
      expect(page?.page, 0);
      expect(page?.totalPages, 3);
    },
  );

  test(
    'on the first of several pages, hasPrevious is false and hasNext is true',
    () async {
      when(() => apiClient.getMyGiftCards(page: 0)).thenAnswer(
        (_) async => const GiftCardPageDto(content: [], page: 0, totalPages: 3),
      );

      final result = await repository.getMyGiftCards(page: 0);

      final page = result.getRight().toNullable();
      expect(page?.hasPrevious, isFalse);
      expect(page?.hasNext, isTrue);
    },
  );

  test('on the last page, hasNext is false and hasPrevious is true', () async {
    when(() => apiClient.getMyGiftCards(page: 2)).thenAnswer(
      (_) async => const GiftCardPageDto(content: [], page: 2, totalPages: 3),
    );

    final result = await repository.getMyGiftCards(page: 2);

    final page = result.getRight().toNullable();
    expect(page?.hasPrevious, isTrue);
    expect(page?.hasNext, isFalse);
  });

  test(
    'on no gift cards at all, hasPrevious and hasNext are both false',
    () async {
      when(() => apiClient.getMyGiftCards(page: 0)).thenAnswer(
        (_) async => const GiftCardPageDto(content: [], page: 0, totalPages: 0),
      );

      final result = await repository.getMyGiftCards(page: 0);

      final page = result.getRight().toNullable();
      expect(page?.hasPrevious, isFalse);
      expect(page?.hasNext, isFalse);
    },
  );

  test('on a DioException, returns the mapped Failure', () async {
    final requestOptions = RequestOptions(path: '/api/v1/giftcards');
    when(() => apiClient.getMyGiftCards(page: 0)).thenThrow(
      DioException(
        requestOptions: requestOptions,
        response: Response(requestOptions: requestOptions, statusCode: 401),
      ),
    );

    final result = await repository.getMyGiftCards(page: 0);

    expect(result.getLeft().toNullable(), isA<UnauthorizedFailure>());
  });
}
