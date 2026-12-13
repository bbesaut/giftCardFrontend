import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:gift_card_front/core/error/failure.dart';
import 'package:gift_card_front/features/gift_cards/domain/entities/gift_card.dart';
import 'package:gift_card_front/features/gift_cards/domain/entities/gift_card_filter.dart';
import 'package:gift_card_front/features/gift_cards/domain/entities/gift_card_page.dart';
import 'package:gift_card_front/features/gift_cards/domain/repositories/gift_card_repository.dart';
import 'package:gift_card_front/features/gift_cards/presentation/cubit/gift_cards_cubit.dart';
import 'package:gift_card_front/features/gift_cards/presentation/cubit/gift_cards_state.dart';
import 'package:mocktail/mocktail.dart';

class _MockGiftCardRepository extends Mock implements GiftCardRepository {}

typedef _Result = Either<Failure, GiftCardPage>;

const _debounce = Duration(milliseconds: 400);

final _after = DateTime(2026, 3, 1);
final _before = DateTime(2026, 3, 31);

const _activeFilter = GiftCardFilter(active: true);
const _inactiveFilter = GiftCardFilter(active: false);
const _codeFilter = GiftCardFilter(code: 'abc');

GiftCardPage _page({
  int page = 0,
  int totalPages = 1,
  int totalElements = 1,
  bool? hasPrevious,
  bool? hasNext,
}) {
  return GiftCardPage(
    items: [
      GiftCard(
        code: 'GC-FINOVAGO-DEMO-001',
        amount: 100.0,
        active: true,
        expirationDate: DateTime(2025, 12, 31),
        createdAt: DateTime(2025, 1, 15),
      ),
    ],
    page: page,
    totalPages: totalPages,
    totalElements: totalElements,
    hasPrevious: hasPrevious ?? page > 0,
    hasNext: hasNext ?? page < totalPages - 1,
  );
}

/// Lets every pending microtask and zero-delay timer run.
Future<void> _settle() => Future<void>.delayed(Duration.zero);

void main() {
  late _MockGiftCardRepository repository;

  setUpAll(() {
    registerFallbackValue(GiftCardFilter.empty);
  });

  setUp(() {
    repository = _MockGiftCardRepository();
    // Default: every request succeeds and echoes the requested page back.
    when(
      () => repository.getMyGiftCards(
        page: any(named: 'page'),
        filter: any(named: 'filter'),
      ),
    ).thenAnswer((invocation) async {
      final page = invocation.namedArguments[#page] as int;
      return Right(_page(page: page, totalPages: 5));
    });
  });

  /// Every filter the repository was asked for, in call order.
  List<GiftCardFilter> requestedFilters() {
    return verify(
      () => repository.getMyGiftCards(
        page: any(named: 'page'),
        filter: captureAny(named: 'filter'),
      ),
    ).captured.cast<GiftCardFilter>();
  }

  void expectNoRepositoryCall() {
    verifyNever(
      () => repository.getMyGiftCards(
        page: any(named: 'page'),
        filter: any(named: 'filter'),
      ),
    );
  }

  test('initial state is GiftCardsState.initial', () {
    expect(GiftCardsCubit(repository).state, const GiftCardsState.initial());
  });

  group('loadPage', () {
    blocTest<GiftCardsCubit, GiftCardsState>(
      'emits [loading, loaded] with the page and the empty filter when the repository returns a Right',
      build: () => GiftCardsCubit(repository),
      act: (cubit) => cubit.loadPage(0),
      expect: () => [
        const GiftCardsState.loading(),
        GiftCardsState.loaded(_page(totalPages: 5), GiftCardFilter.empty),
      ],
    );

    blocTest<GiftCardsCubit, GiftCardsState>(
      'loaded exposes totalElements',
      build: () {
        when(
          () => repository.getMyGiftCards(
            page: any(named: 'page'),
            filter: any(named: 'filter'),
          ),
        ).thenAnswer((_) async => Right(_page(totalElements: 42)));
        return GiftCardsCubit(repository);
      },
      act: (cubit) => cubit.loadPage(0),
      expect: () => [
        const GiftCardsState.loading(),
        isA<GiftCardsLoaded>().having(
          (state) => state.page.totalElements,
          'page.totalElements',
          42,
        ),
      ],
    );

    blocTest<GiftCardsCubit, GiftCardsState>(
      'loadPage requests the given page with the empty filter by default',
      build: () => GiftCardsCubit(repository),
      act: (cubit) => cubit.loadPage(2),
      verify: (_) {
        verify(
          () =>
              repository.getMyGiftCards(page: 2, filter: GiftCardFilter.empty),
        ).called(1);
      },
    );

    blocTest<GiftCardsCubit, GiftCardsState>(
      'loadPage keeps the current filter',
      build: () => GiftCardsCubit(repository),
      act: (cubit) async {
        cubit.setActive(true);
        await _settle();
        cubit.loadPage(2);
        await _settle();
      },
      skip: 2,
      expect: () => [
        const GiftCardsState.loading(filter: _activeFilter),
        GiftCardsState.loaded(_page(page: 2, totalPages: 5), _activeFilter),
      ],
      verify: (_) {
        verify(() => repository.getMyGiftCards(page: 2, filter: _activeFilter))
            .called(1);
      },
    );
  });

  group('setCode', () {
    // Debounce tests run in testWidgets only to get its fake clock
    // (tester.pump advances time) without adding a fake_async dependency.
    testWidgets('does not call the repository before 400ms', (tester) async {
      final cubit = GiftCardsCubit(repository);

      cubit.setCode('abc');
      await tester.pump(const Duration(milliseconds: 399));

      expectNoRepositoryCall();
      await cubit.close();
    });

    testWidgets('calls the repository once after 400ms', (tester) async {
      final cubit = GiftCardsCubit(repository);

      cubit.setCode('abc');
      await tester.pump(_debounce);

      verify(() => repository.getMyGiftCards(page: 0, filter: _codeFilter))
          .called(1);
      await cubit.close();
    });

    testWidgets('restarts the debounce on every keystroke', (tester) async {
      final cubit = GiftCardsCubit(repository);

      cubit.setCode('a');
      await tester.pump(const Duration(milliseconds: 300));
      cubit.setCode('ab');
      await tester.pump(const Duration(milliseconds: 300));
      cubit.setCode('abc');
      await tester.pump(const Duration(milliseconds: 399));
      expectNoRepositoryCall();

      await tester.pump(const Duration(milliseconds: 1));

      expect(requestedFilters(), [_codeFilter]);
      await cubit.close();
    });

    testWidgets('resets to page 0 when the user was on page 3', (tester) async {
      final cubit = GiftCardsCubit(repository);
      cubit.loadPage(3);
      await tester.pump();

      cubit.setCode('abc');
      await tester.pump(_debounce);

      verify(() => repository.getMyGiftCards(page: 0, filter: _codeFilter))
          .called(1);
      await cubit.close();
    });

    testWidgets('a blank value removes the code filter', (tester) async {
      final cubit = GiftCardsCubit(repository);
      cubit.setCode('abc');
      await tester.pump(_debounce);

      cubit.setCode('   ');
      await tester.pump(_debounce);

      expect(requestedFilters(), [_codeFilter, GiftCardFilter.empty]);
      await cubit.close();
    });

    testWidgets('trims the code', (tester) async {
      final cubit = GiftCardsCubit(repository);

      cubit.setCode('  abc  ');
      await tester.pump(_debounce);

      expect(requestedFilters(), [_codeFilter]);
      await cubit.close();
    });

    testWidgets('does not reload when the normalized code is unchanged', (
      tester,
    ) async {
      final cubit = GiftCardsCubit(repository);

      // Blank while there is no code yet: nothing to change.
      cubit.setCode('   ');
      await tester.pump(_debounce);
      expectNoRepositoryCall();

      cubit.setCode('abc');
      await tester.pump(_debounce);
      // Same code once trimmed: no second request.
      cubit.setCode('  abc ');
      await tester.pump(_debounce);

      expect(requestedFilters(), [_codeFilter]);
      await cubit.close();
    });

    testWidgets('keeps the other filters', (tester) async {
      final cubit = GiftCardsCubit(repository);
      cubit.setActive(true);
      cubit.setDateRange(createdAfter: _after, createdBefore: _before);
      await tester.pump();

      cubit.setCode('abc');
      await tester.pump(_debounce);

      expect(
        requestedFilters().last,
        GiftCardFilter(
          code: 'abc',
          active: true,
          createdAfter: _after,
          createdBefore: _before,
        ),
      );
      await cubit.close();
    });

    testWidgets('close cancels a pending debounce', (tester) async {
      final cubit = GiftCardsCubit(repository);

      cubit.setCode('abc');
      await cubit.close();
      await tester.pump(_debounce * 2);

      expectNoRepositoryCall();
    });
  });

  group('setActive', () {
    blocTest<GiftCardsCubit, GiftCardsState>(
      'setActive(true) reloads page 0 immediately, even when the user was on page 2',
      build: () => GiftCardsCubit(repository),
      act: (cubit) async {
        cubit.loadPage(2);
        await _settle();
        cubit.setActive(true);
        await _settle();
      },
      skip: 2,
      expect: () => [
        const GiftCardsState.loading(filter: _activeFilter),
        GiftCardsState.loaded(_page(totalPages: 5), _activeFilter),
      ],
    );

    blocTest<GiftCardsCubit, GiftCardsState>(
      'setActive(false) reloads page 0 immediately with active false',
      build: () => GiftCardsCubit(repository),
      act: (cubit) async {
        cubit.setActive(false);
        await _settle();
      },
      expect: () => [
        const GiftCardsState.loading(filter: _inactiveFilter),
        GiftCardsState.loaded(_page(totalPages: 5), _inactiveFilter),
      ],
    );

    blocTest<GiftCardsCubit, GiftCardsState>(
      'setActive(null) removes the status filter and reloads page 0',
      build: () => GiftCardsCubit(repository),
      act: (cubit) async {
        cubit.setActive(true);
        await _settle();
        cubit.setActive(null);
        await _settle();
      },
      skip: 2,
      expect: () => [
        const GiftCardsState.loading(),
        GiftCardsState.loaded(_page(totalPages: 5), GiftCardFilter.empty),
      ],
    );

    blocTest<GiftCardsCubit, GiftCardsState>(
      'setActive keeps the date range',
      build: () => GiftCardsCubit(repository),
      act: (cubit) async {
        cubit.setDateRange(createdAfter: _after, createdBefore: _before);
        await _settle();
        cubit.setActive(false);
        await _settle();
      },
      skip: 2,
      expect: () {
        final filter = GiftCardFilter(
          active: false,
          createdAfter: _after,
          createdBefore: _before,
        );
        return [
          GiftCardsState.loading(filter: filter),
          GiftCardsState.loaded(_page(totalPages: 5), filter),
        ];
      },
    );

    testWidgets('setCode then setActive combine both filters', (tester) async {
      final cubit = GiftCardsCubit(repository);

      cubit.setCode('abc');
      await tester.pump(const Duration(milliseconds: 100));
      cubit.setActive(true);
      await tester.pump(_debounce);

      expect(
        requestedFilters().last,
        const GiftCardFilter(code: 'abc', active: true),
      );
      await cubit.close();
    });
  });

  group('setDateRange', () {
    blocTest<GiftCardsCubit, GiftCardsState>(
      'with both dates reloads page 0 immediately',
      build: () => GiftCardsCubit(repository),
      act: (cubit) async {
        cubit.setDateRange(createdAfter: _after, createdBefore: _before);
        await _settle();
      },
      expect: () {
        final filter = GiftCardFilter(
          createdAfter: _after,
          createdBefore: _before,
        );
        return [
          GiftCardsState.loading(filter: filter),
          GiftCardsState.loaded(_page(totalPages: 5), filter),
        ];
      },
    );

    blocTest<GiftCardsCubit, GiftCardsState>(
      'with only a start date sets createdAfter alone',
      build: () => GiftCardsCubit(repository),
      act: (cubit) async {
        cubit.setDateRange(createdAfter: _after);
        await _settle();
      },
      expect: () {
        final filter = GiftCardFilter(createdAfter: _after);
        return [
          GiftCardsState.loading(filter: filter),
          GiftCardsState.loaded(_page(totalPages: 5), filter),
        ];
      },
    );

    blocTest<GiftCardsCubit, GiftCardsState>(
      'with only an end date sets createdBefore alone',
      build: () => GiftCardsCubit(repository),
      act: (cubit) async {
        cubit.setDateRange(createdBefore: _before);
        await _settle();
      },
      expect: () {
        final filter = GiftCardFilter(createdBefore: _before);
        return [
          GiftCardsState.loading(filter: filter),
          GiftCardsState.loaded(_page(totalPages: 5), filter),
        ];
      },
    );

    blocTest<GiftCardsCubit, GiftCardsState>(
      'cleared removes both dates and keeps the active filter',
      build: () => GiftCardsCubit(repository),
      act: (cubit) async {
        cubit.setActive(true);
        await _settle();
        cubit.setDateRange(createdAfter: _after, createdBefore: _before);
        await _settle();
        cubit.setDateRange();
        await _settle();
      },
      skip: 4,
      expect: () => [
        const GiftCardsState.loading(filter: _activeFilter),
        GiftCardsState.loaded(_page(totalPages: 5), _activeFilter),
      ],
    );

    blocTest<GiftCardsCubit, GiftCardsState>(
      'keeps the active filter and resets to page 0',
      build: () => GiftCardsCubit(repository),
      act: (cubit) async {
        cubit.setActive(true);
        await _settle();
        cubit.loadPage(2);
        await _settle();
        cubit.setDateRange(createdAfter: _after, createdBefore: _before);
        await _settle();
      },
      skip: 4,
      expect: () {
        final filter = GiftCardFilter(
          active: true,
          createdAfter: _after,
          createdBefore: _before,
        );
        return [
          GiftCardsState.loading(filter: filter),
          GiftCardsState.loaded(_page(totalPages: 5), filter),
        ];
      },
    );

    testWidgets('keeps the code filter', (tester) async {
      final cubit = GiftCardsCubit(repository);
      cubit.setCode('abc');
      await tester.pump(_debounce);

      cubit.setDateRange(createdAfter: _after);
      await tester.pump();

      expect(
        requestedFilters().last,
        GiftCardFilter(code: 'abc', createdAfter: _after),
      );
      await cubit.close();
    });
  });

  group('clearFilters', () {
    blocTest<GiftCardsCubit, GiftCardsState>(
      'reloads page 0 with the empty filter immediately',
      build: () => GiftCardsCubit(repository),
      act: (cubit) async {
        cubit.setActive(true);
        await _settle();
        cubit.loadPage(2);
        await _settle();
        cubit.clearFilters();
        await _settle();
      },
      skip: 4,
      expect: () => [
        const GiftCardsState.loading(),
        GiftCardsState.loaded(_page(totalPages: 5), GiftCardFilter.empty),
      ],
    );

    testWidgets('cancels a pending setCode debounce', (tester) async {
      final cubit = GiftCardsCubit(repository);
      cubit.setActive(true);
      await tester.pump();

      cubit.setCode('abc');
      await tester.pump(const Duration(milliseconds: 100));
      cubit.clearFilters();
      await tester.pump(_debounce * 2);

      expect(requestedFilters(), [_activeFilter, GiftCardFilter.empty]);
      await cubit.close();
    });

    blocTest<GiftCardsCubit, GiftCardsState>(
      'does not reload when no filter is active',
      build: () => GiftCardsCubit(repository),
      act: (cubit) async {
        cubit.clearFilters();
        await _settle();
      },
      expect: () => <GiftCardsState>[],
      verify: (_) {
        verifyNever(
          () => repository.getMyGiftCards(
            page: any(named: 'page'),
            filter: any(named: 'filter'),
          ),
        );
      },
    );
  });

  group('stale responses', () {
    late List<Completer<_Result>> pending;

    setUp(() {
      pending = [];
      when(
        () => repository.getMyGiftCards(
          page: any(named: 'page'),
          filter: any(named: 'filter'),
        ),
      ).thenAnswer((_) {
        final completer = Completer<_Result>();
        pending.add(completer);
        return completer.future;
      });
    });

    blocTest<GiftCardsCubit, GiftCardsState>(
      'a slower older response does not overwrite a newer one',
      build: () => GiftCardsCubit(repository),
      act: (cubit) async {
        cubit.loadPage(0); // older, no filter
        cubit.setActive(true); // newer
        pending[1].complete(Right(_page(totalElements: 5)));
        await _settle();
        pending[0].complete(Right(_page(totalElements: 100)));
        await _settle();
      },
      expect: () => [
        const GiftCardsState.loading(),
        const GiftCardsState.loading(filter: _activeFilter),
        GiftCardsState.loaded(_page(totalElements: 5), _activeFilter),
      ],
    );

    blocTest<GiftCardsCubit, GiftCardsState>(
      'a stale failure does not overwrite a newer loaded state',
      build: () => GiftCardsCubit(repository),
      act: (cubit) async {
        cubit.loadPage(0); // older
        cubit.setActive(true); // newer
        pending[1].complete(Right(_page(totalElements: 5)));
        await _settle();
        pending[0].complete(const Left(ServerFailure('Boom')));
        await _settle();
      },
      expect: () => [
        const GiftCardsState.loading(),
        const GiftCardsState.loading(filter: _activeFilter),
        GiftCardsState.loaded(_page(totalElements: 5), _activeFilter),
      ],
    );

    blocTest<GiftCardsCubit, GiftCardsState>(
      'a stale response is ignored after a page change',
      build: () => GiftCardsCubit(repository),
      act: (cubit) async {
        cubit.loadPage(0); // older
        cubit.loadPage(1); // newer
        pending[1].complete(Right(_page(page: 1, totalPages: 3)));
        await _settle();
        pending[0].complete(Right(_page(totalPages: 3)));
        await _settle();
      },
      expect: () => [
        const GiftCardsState.loading(),
        GiftCardsState.loaded(
          _page(page: 1, totalPages: 3),
          GiftCardFilter.empty,
        ),
      ],
    );
  });

  group('errors', () {
    blocTest<GiftCardsCubit, GiftCardsState>(
      'emits [loading, failure] with the Failure message when the repository returns a Left',
      build: () {
        when(
          () => repository.getMyGiftCards(
            page: any(named: 'page'),
            filter: any(named: 'filter'),
          ),
        ).thenAnswer(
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
      'a failure keeps the current filter',
      build: () {
        when(
          () => repository.getMyGiftCards(
            page: any(named: 'page'),
            filter: any(named: 'filter'),
          ),
        ).thenAnswer((_) async => const Left(ServerFailure('Boom')));
        return GiftCardsCubit(repository);
      },
      act: (cubit) async {
        cubit.setActive(true);
        await _settle();
      },
      expect: () => [
        const GiftCardsState.loading(filter: _activeFilter),
        const GiftCardsState.failure('Boom', filter: _activeFilter),
      ],
    );

    blocTest<GiftCardsCubit, GiftCardsState>(
      'a 429 failure uses the Failure message',
      build: () {
        when(
          () => repository.getMyGiftCards(
            page: any(named: 'page'),
            filter: any(named: 'filter'),
          ),
        ).thenAnswer(
          (_) async => const Left(
            RateLimitFailure(
              'Too many requests',
              retryAfter: Duration(seconds: 30),
            ),
          ),
        );
        return GiftCardsCubit(repository);
      },
      act: (cubit) => cubit.loadPage(0),
      expect: () => [
        const GiftCardsState.loading(),
        const GiftCardsState.failure('Too many requests'),
      ],
    );

    blocTest<GiftCardsCubit, GiftCardsState>(
      'retry reloads the same page with the same filter after a failure',
      build: () {
        when(
          () =>
              repository.getMyGiftCards(page: 2, filter: any(named: 'filter')),
        ).thenAnswer((_) async => const Left(ServerFailure('Boom')));
        return GiftCardsCubit(repository);
      },
      act: (cubit) async {
        cubit.setActive(true);
        await _settle();
        cubit.loadPage(2);
        await _settle();
        cubit.retry();
        await _settle();
      },
      verify: (_) {
        verify(() => repository.getMyGiftCards(page: 2, filter: _activeFilter))
            .called(2);
      },
    );

    blocTest<GiftCardsCubit, GiftCardsState>(
      'retry after changing a filter on page 2 reloads page 0',
      build: () {
        var failNext = false;
        when(
          () => repository.getMyGiftCards(
            page: any(named: 'page'),
            filter: any(named: 'filter'),
          ),
        ).thenAnswer((invocation) async {
          final page = invocation.namedArguments[#page] as int;
          if (failNext) {
            failNext = false;
            return const Left(ServerFailure('Boom'));
          }
          if (page == 2) failNext = true; // the next call (setActive) fails
          return Right(_page(page: page, totalPages: 5));
        });
        return GiftCardsCubit(repository);
      },
      act: (cubit) async {
        cubit.loadPage(2);
        await _settle();
        cubit.setActive(true); // fails, and resets to page 0
        await _settle();
        cubit.retry();
        await _settle();
      },
      verify: (_) {
        verify(() => repository.getMyGiftCards(page: 0, filter: _activeFilter))
            .called(2);
        verifyNever(
          () => repository.getMyGiftCards(page: 2, filter: _activeFilter),
        );
      },
    );

    blocTest<GiftCardsCubit, GiftCardsState>(
      'retry then success emits loaded with the filter',
      build: () {
        var calls = 0;
        when(
          () => repository.getMyGiftCards(
            page: any(named: 'page'),
            filter: any(named: 'filter'),
          ),
        ).thenAnswer((_) async {
          calls++;
          return calls == 1
              ? const Left(ServerFailure('Boom'))
              : Right(_page(totalPages: 5));
        });
        return GiftCardsCubit(repository);
      },
      act: (cubit) async {
        cubit.setActive(true);
        await _settle();
        cubit.retry();
        await _settle();
      },
      expect: () => [
        const GiftCardsState.loading(filter: _activeFilter),
        const GiftCardsState.failure('Boom', filter: _activeFilter),
        const GiftCardsState.loading(filter: _activeFilter),
        GiftCardsState.loaded(_page(totalPages: 5), _activeFilter),
      ],
    );
  });
}
