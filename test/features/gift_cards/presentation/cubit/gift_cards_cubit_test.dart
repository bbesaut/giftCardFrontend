import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:gift_card_front/core/error/failure.dart';
import 'package:gift_card_front/features/gift_cards/domain/entities/gift_card.dart';
import 'package:gift_card_front/features/gift_cards/domain/entities/gift_card_page.dart';
import 'package:gift_card_front/features/gift_cards/domain/repositories/gift_card_repository.dart';
import 'package:gift_card_front/features/gift_cards/presentation/cubit/gift_cards_cubit.dart';
import 'package:gift_card_front/features/gift_cards/presentation/cubit/gift_cards_state.dart';
import 'package:mocktail/mocktail.dart';

class _MockGiftCardRepository extends Mock implements GiftCardRepository {}

void main() {
  late _MockGiftCardRepository repository;

  setUp(() {
    repository = _MockGiftCardRepository();
  });

  test('initial state is GiftCardsState.initial', () {
    expect(GiftCardsCubit(repository).state, const GiftCardsState.initial());
  });

  blocTest<GiftCardsCubit, GiftCardsState>(
    'emits [loading, loaded] with the page when the repository returns a Right',
    build: () {
      when(() => repository.getMyGiftCards(page: 0)).thenAnswer(
        (_) async => Right(
          GiftCardPage(
            items: [
              GiftCard(
                code: 'GC-FINOVAGO-DEMO-001',
                amount: 100.0,
                active: true,
                expirationDate: DateTime(2025, 12, 31),
                createdAt: DateTime(2025, 1, 15),
              ),
            ],
            page: 0,
            totalPages: 1,
            hasPrevious: false,
            hasNext: false,
          ),
        ),
      );
      return GiftCardsCubit(repository);
    },
    act: (cubit) => cubit.loadPage(0),
    expect: () => [
      const GiftCardsState.loading(),
      isA<GiftCardsLoaded>().having(
        (state) => state.page.items.single.code,
        'page.items.single.code',
        'GC-FINOVAGO-DEMO-001',
      ),
    ],
  );

  blocTest<GiftCardsCubit, GiftCardsState>(
    'emits [loading, failure] with the Failure message when the repository returns a Left',
    build: () {
      when(() => repository.getMyGiftCards(page: 0)).thenAnswer(
        (_) async =>
            const Left(UnauthorizedFailure('Invalid or missing JWT token')),
      );
      return GiftCardsCubit(repository);
    },
    act: (cubit) => cubit.loadPage(0),
    expect: () => [
      const GiftCardsState.loading(),
      const GiftCardsState.failure('Invalid or missing JWT token'),
    ],
  );

  blocTest<GiftCardsCubit, GiftCardsState>(
    'loadPage requests the given page from the repository',
    build: () {
      when(() => repository.getMyGiftCards(page: 2)).thenAnswer(
        (_) async => Right(
          GiftCardPage(
            items: const [],
            page: 2,
            totalPages: 3,
            hasPrevious: true,
            hasNext: false,
          ),
        ),
      );
      return GiftCardsCubit(repository);
    },
    act: (cubit) => cubit.loadPage(2),
    verify: (_) {
      verify(() => repository.getMyGiftCards(page: 2)).called(1);
    },
  );
}
