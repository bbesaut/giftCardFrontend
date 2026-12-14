import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gift_card_front/core/error/failure.dart';
import 'package:gift_card_front/features/gift_cards/data/datasources/gift_card_api_client.dart';
import 'package:gift_card_front/features/gift_cards/data/dtos/gift_card_page_dto.dart';
import 'package:gift_card_front/features/gift_cards/data/dtos/gift_card_response_dto.dart';
import 'package:gift_card_front/features/gift_cards/data/repositories/gift_card_repository_impl.dart';
import 'package:gift_card_front/features/gift_cards/domain/entities/gift_card_filter.dart';
import 'package:mocktail/mocktail.dart';

class _MockGiftCardApiClient extends Mock implements GiftCardApiClient {}

void main() {
  late _MockGiftCardApiClient apiClient;
  late GiftCardRepositoryImpl repository;

  setUpAll(() {
    registerFallbackValue(GiftCardFilter.empty);
  });

  setUp(() {
    apiClient = _MockGiftCardApiClient();
    repository = GiftCardRepositoryImpl(apiClient);
  });

  When<Future<GiftCardPageDto>> stubClient({required int page}) => when(
    () => apiClient.getMyGiftCards(
      page: page,
      filter: any(named: 'filter'),
    ),
  );

  test(
    'on success, maps the DTO page to a GiftCardPage with its items',
    () async {
      stubClient(page: 0).thenAnswer(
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
          totalElements: 42,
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

  test('maps totalElements from the DTO into the GiftCardPage', () async {
    stubClient(page: 0).thenAnswer(
      (_) async => const GiftCardPageDto(
        content: [],
        page: 0,
        totalPages: 3,
        totalElements: 42,
      ),
    );

    final result = await repository.getMyGiftCards(page: 0);

    expect(result.getRight().toNullable()?.totalElements, 42);
  });

  test('forwards the filter to the api client', () async {
    final filter = GiftCardFilter(
      code: 'abc',
      active: true,
      createdAfter: DateTime(2026, 3, 1),
      createdBefore: DateTime(2026, 3, 31),
    );
    stubClient(page: 2).thenAnswer(
      (_) async => const GiftCardPageDto(
        content: [],
        page: 2,
        totalPages: 3,
        totalElements: 50,
      ),
    );

    await repository.getMyGiftCards(page: 2, filter: filter);

    verify(() => apiClient.getMyGiftCards(page: 2, filter: filter)).called(1);
  });

  test('uses the empty filter when none is given', () async {
    stubClient(page: 0).thenAnswer(
      (_) async => const GiftCardPageDto(
        content: [],
        page: 0,
        totalPages: 0,
        totalElements: 0,
      ),
    );

    await repository.getMyGiftCards(page: 0);

    verify(
      () => apiClient.getMyGiftCards(page: 0, filter: GiftCardFilter.empty),
    ).called(1);
  });

  test('when nothing matches the filter, returns a page with no items and totalElements 0', () async {
    stubClient(page: 0).thenAnswer(
      (_) async => const GiftCardPageDto(
        content: [],
        page: 0,
        totalPages: 0,
        totalElements: 0,
      ),
    );

    final result = await repository.getMyGiftCards(
      page: 0,
      filter: const GiftCardFilter(code: 'nope'),
    );

    final page = result.getRight().toNullable();
    expect(page?.items, isEmpty);
    expect(page?.totalElements, 0);
  });

  test(
    'on the first of several pages, hasPrevious is false and hasNext is true',
    () async {
      stubClient(page: 0).thenAnswer(
        (_) async => const GiftCardPageDto(
          content: [],
          page: 0,
          totalPages: 3,
          totalElements: 50,
        ),
      );

      final result = await repository.getMyGiftCards(page: 0);

      final page = result.getRight().toNullable();
      expect(page?.hasPrevious, isFalse);
      expect(page?.hasNext, isTrue);
    },
  );

  test('on the last page, hasNext is false and hasPrevious is true', () async {
    stubClient(page: 2).thenAnswer(
      (_) async => const GiftCardPageDto(
        content: [],
        page: 2,
        totalPages: 3,
        totalElements: 50,
      ),
    );

    final result = await repository.getMyGiftCards(page: 2);

    final page = result.getRight().toNullable();
    expect(page?.hasPrevious, isTrue);
    expect(page?.hasNext, isFalse);
  });

  test(
    'on no gift cards at all, hasPrevious and hasNext are both false',
    () async {
      stubClient(page: 0).thenAnswer(
        (_) async => const GiftCardPageDto(
          content: [],
          page: 0,
          totalPages: 0,
          totalElements: 0,
        ),
      );

      final result = await repository.getMyGiftCards(page: 0);

      final page = result.getRight().toNullable();
      expect(page?.hasPrevious, isFalse);
      expect(page?.hasNext, isFalse);
    },
  );

  test('on a DioException, returns the mapped Failure', () async {
    final requestOptions = RequestOptions(path: '/api/v1/giftcards');
    stubClient(page: 0).thenThrow(
      DioException(
        requestOptions: requestOptions,
        response: Response(requestOptions: requestOptions, statusCode: 401),
      ),
    );

    final result = await repository.getMyGiftCards(page: 0);

    expect(result.getLeft().toNullable(), isA<UnauthorizedFailure>());
  });

  test('on a 429 with a filter, returns a RateLimitFailure', () async {
    final requestOptions = RequestOptions(path: '/api/v1/giftcards');
    stubClient(page: 0).thenThrow(
      DioException(
        requestOptions: requestOptions,
        response: Response(requestOptions: requestOptions, statusCode: 429),
      ),
    );

    final result = await repository.getMyGiftCards(
      page: 0,
      filter: const GiftCardFilter(code: 'abc'),
    );

    expect(result.getLeft().toNullable(), isA<RateLimitFailure>());
  });

  test('on a network error, returns a NetworkFailure', () async {
    final requestOptions = RequestOptions(path: '/api/v1/giftcards');
    stubClient(page: 0).thenThrow(
      DioException(
        requestOptions: requestOptions,
        type: DioExceptionType.connectionError,
      ),
    );

    final result = await repository.getMyGiftCards(page: 0);

    expect(result.getLeft().toNullable(), isA<NetworkFailure>());
  });
}
