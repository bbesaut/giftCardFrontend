import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gift_card_front/features/gift_cards/domain/entities/gift_card.dart';
import 'package:gift_card_front/features/gift_cards/domain/entities/gift_card_filter.dart';
import 'package:gift_card_front/features/gift_cards/domain/entities/gift_card_page.dart';
import 'package:gift_card_front/features/gift_cards/presentation/cubit/gift_cards_cubit.dart';
import 'package:gift_card_front/features/gift_cards/presentation/cubit/gift_cards_state.dart';
import 'package:gift_card_front/features/gift_cards/presentation/pages/gift_cards_page.dart';
import 'package:gift_card_front/features/gift_cards/presentation/widgets/gift_card_date_filter.dart';
import 'package:gift_card_front/features/gift_cards/presentation/widgets/gift_card_list_item.dart';
import 'package:gift_card_front/features/gift_cards/presentation/widgets/gift_card_status_filter.dart';
import 'package:gift_card_front/features/gift_cards/presentation/widgets/gift_cards_search_bar.dart';
import 'package:gift_card_front/features/gift_cards/presentation/widgets/pagination_controls.dart';
import 'package:gift_card_front/features/gift_cards/presentation/widgets/results_count.dart';
import 'package:mocktail/mocktail.dart';

class _MockGiftCardsCubit extends MockCubit<GiftCardsState>
    implements GiftCardsCubit {}

Widget _wrap(GiftCardsCubit cubit) {
  return MaterialApp(
    home: BlocProvider<GiftCardsCubit>.value(
      value: cubit,
      child: const GiftCardsPage(),
    ),
  );
}

GiftCard _card(String code, {bool active = true}) {
  return GiftCard(
    code: code,
    amount: 100,
    active: active,
    expirationDate: DateTime(2025, 12, 31),
    createdAt: DateTime(2025, 1, 15),
  );
}

GiftCardsState _loaded({
  int items = 1,
  int page = 0,
  int totalPages = 1,
  int? totalElements,
  GiftCardFilter filter = GiftCardFilter.empty,
}) {
  return GiftCardsState.loaded(
    GiftCardPage(
      items: [for (var i = 0; i < items; i++) _card('GC-FINOVAGO-DEMO-$i')],
      page: page,
      totalPages: totalPages,
      totalElements: totalElements ?? items,
      hasPrevious: page > 0,
      hasNext: page < totalPages - 1,
    ),
    filter,
  );
}

Finder _inside<T extends Widget>(Finder matching) {
  return find.descendant(of: find.byType(T), matching: matching);
}

Finder _clearButton() {
  return find.ancestor(
    of: find.text('Clear'),
    matching: find.byWidgetPredicate((widget) => widget is ButtonStyleButton),
  );
}

Finder _dateField(String label) {
  return find.descendant(
    of: find.byType(GiftCardDateFilter),
    matching: find.widgetWithText(TextField, label),
  );
}

String _dateFieldText(WidgetTester tester, String label) {
  return tester.widget<TextField>(_dateField(label)).controller!.text;
}

Set<bool?> _selectedStatus(WidgetTester tester) {
  return tester
      .widget<SegmentedButton<bool?>>(find.byType(SegmentedButton<bool?>))
      .selected;
}

void main() {
  late _MockGiftCardsCubit cubit;

  setUp(() {
    cubit = _MockGiftCardsCubit();
    when(() => cubit.loadPage(any())).thenAnswer((_) async {});
    when(() => cubit.setCode(any())).thenAnswer((_) async {});
    when(() => cubit.setActive(any())).thenAnswer((_) async {});
    when(
      () => cubit.setDateRange(
        createdAfter: any(named: 'createdAfter'),
        createdBefore: any(named: 'createdBefore'),
      ),
    ).thenAnswer((_) async {});
    when(() => cubit.clearFilters()).thenAnswer((_) async {});
    when(() => cubit.retry()).thenAnswer((_) async {});
  });

  group('loading and first display', () {
    testWidgets('loads page 0 on open', (tester) async {
      when(() => cubit.state).thenReturn(const GiftCardsState.initial());

      await tester.pumpWidget(_wrap(cubit));

      verify(() => cubit.loadPage(0)).called(1);
    });

    testWidgets('shows a loading indicator while GiftCardsLoading', (
      tester,
    ) async {
      when(() => cubit.state).thenReturn(const GiftCardsState.loading());

      await tester.pumpWidget(_wrap(cubit));

      expect(find.byType(CircularProgressIndicator), findsOneWidget);
    });

    testWidgets(
      'shows one GiftCardListItem per card plus pagination controls',
      (tester) async {
        when(() => cubit.state)
            .thenReturn(_loaded(items: 2, totalPages: 2, totalElements: 22));

        await tester.pumpWidget(_wrap(cubit));

        expect(find.byType(GiftCardListItem), findsNWidgets(2));
        expect(find.byType(PaginationControls), findsOneWidget);
      },
    );
  });

  group('filter controls', () {
    testWidgets(
      'shows the search bar, the status filter, the date filter and the Clear button',
      (tester) async {
        when(() => cubit.state).thenReturn(_loaded());

        await tester.pumpWidget(_wrap(cubit));

        expect(find.byType(GiftCardsSearchBar), findsOneWidget);
        expect(find.byType(GiftCardStatusFilter), findsOneWidget);
        expect(find.byType(GiftCardDateFilter), findsOneWidget);
        expect(find.text('Clear'), findsOneWidget);
      },
    );

    testWidgets('keeps the controls visible while loading', (tester) async {
      when(() => cubit.state).thenReturn(const GiftCardsState.loading());

      await tester.pumpWidget(_wrap(cubit));

      expect(find.byType(GiftCardsSearchBar), findsOneWidget);
      expect(find.byType(GiftCardStatusFilter), findsOneWidget);
      expect(find.byType(GiftCardDateFilter), findsOneWidget);
      expect(find.text('Clear'), findsOneWidget);
    });

    testWidgets('keeps the controls visible after a failure', (tester) async {
      when(
        () => cubit.state,
      ).thenReturn(const GiftCardsState.failure('Could not reach the server.'));

      await tester.pumpWidget(_wrap(cubit));

      expect(find.byType(GiftCardsSearchBar), findsOneWidget);
      expect(find.byType(GiftCardStatusFilter), findsOneWidget);
      expect(find.byType(GiftCardDateFilter), findsOneWidget);
      expect(find.text('Clear'), findsOneWidget);
    });

    testWidgets('shows the filter of the state in the controls', (
      tester,
    ) async {
      when(() => cubit.state).thenReturn(
        _loaded(
          filter: GiftCardFilter(
            code: 'GC-42',
            active: true,
            createdAfter: DateTime(2026, 3, 5),
            createdBefore: DateTime(2027, 4, 17),
          ),
        ),
      );

      await tester.pumpWidget(_wrap(cubit));

      expect(_inside<GiftCardsSearchBar>(find.text('GC-42')), findsOneWidget);
      expect(_selectedStatus(tester), {true});
      expect(_dateFieldText(tester, 'From'), '05.03.2026');
      expect(_dateFieldText(tester, 'To'), '17.04.2027');
      expect(
        tester.widget<ButtonStyleButton>(_clearButton()).onPressed,
        isNotNull,
      );
    });

    testWidgets('typing in the search bar calls setCode', (tester) async {
      when(() => cubit.state).thenReturn(_loaded());

      await tester.pumpWidget(_wrap(cubit));
      await tester.enterText(
        _inside<GiftCardsSearchBar>(find.byType(TextField)),
        'GC-42',
      );

      verify(() => cubit.setCode('GC-42')).called(1);
    });

    testWidgets('selecting Active calls setActive(true)', (tester) async {
      when(() => cubit.state).thenReturn(_loaded());

      await tester.pumpWidget(_wrap(cubit));
      await tester.tap(_inside<GiftCardStatusFilter>(find.text('Active')));

      verify(() => cubit.setActive(true)).called(1);
    });

    testWidgets('selecting Inactive calls setActive(false)', (tester) async {
      when(() => cubit.state).thenReturn(_loaded());

      await tester.pumpWidget(_wrap(cubit));
      await tester.tap(_inside<GiftCardStatusFilter>(find.text('Inactive')));

      verify(() => cubit.setActive(false)).called(1);
    });

    testWidgets('selecting All calls setActive(null)', (tester) async {
      when(() => cubit.state)
          .thenReturn(_loaded(filter: const GiftCardFilter(active: true)));

      await tester.pumpWidget(_wrap(cubit));
      await tester.tap(_inside<GiftCardStatusFilter>(find.text('All')));

      verify(() => cubit.setActive(null)).called(1);
    });

    testWidgets(
      'typing a date in From and in To calls setDateRange with both dates',
      (tester) async {
        when(() => cubit.state).thenReturn(_loaded());

        await tester.pumpWidget(_wrap(cubit));
        await tester.enterText(_dateField('From'), '10032026');
        await tester.enterText(_dateField('To'), '12032026');

        verify(
          () => cubit.setDateRange(
            createdAfter: DateTime(2026, 3, 10),
            createdBefore: DateTime(2026, 3, 12),
          ),
        ).called(1);
      },
    );

    testWidgets(
      'typing a date in From only calls setDateRange with a null To',
      (tester) async {
        when(() => cubit.state).thenReturn(_loaded());

        await tester.pumpWidget(_wrap(cubit));
        await tester.enterText(_dateField('From'), '10032026');

        verify(
          () => cubit.setDateRange(
            createdAfter: DateTime(2026, 3, 10),
            createdBefore: null,
          ),
        ).called(1);
      },
    );
  });

  group('styling', () {
    testWidgets('the status filter uses a 4 px border radius', (tester) async {
      when(() => cubit.state).thenReturn(_loaded());

      await tester.pumpWidget(_wrap(cubit));

      final button = tester.widget<SegmentedButton<bool?>>(
        find.byType(SegmentedButton<bool?>),
      );
      expect(
        button.style?.shape?.resolve(<WidgetState>{}),
        isA<RoundedRectangleBorder>().having(
          (shape) => shape.borderRadius,
          'borderRadius',
          BorderRadius.circular(4),
        ),
      );
    });

    testWidgets('the Clear button uses a 4 px border radius', (tester) async {
      when(() => cubit.state).thenReturn(_loaded());

      await tester.pumpWidget(_wrap(cubit));

      final button = tester.widget<ButtonStyleButton>(_clearButton());
      expect(
        button.style?.shape?.resolve(<WidgetState>{}),
        isA<RoundedRectangleBorder>().having(
          (shape) => shape.borderRadius,
          'borderRadius',
          BorderRadius.circular(4),
        ),
      );
    });
  });

  group('Clear button', () {
    testWidgets('is disabled when no filter is active', (tester) async {
      when(() => cubit.state).thenReturn(_loaded());

      await tester.pumpWidget(_wrap(cubit));

      expect(
        tester.widget<ButtonStyleButton>(_clearButton()).onPressed,
        isNull,
      );
    });

    testWidgets(
      'tapping Clear calls clearFilters and resets the field, the status and the dates',
      (tester) async {
        final states = StreamController<GiftCardsState>.broadcast();
        addTearDown(states.close);
        whenListen(
          cubit,
          states.stream,
          initialState: _loaded(
            filter: GiftCardFilter(
              code: 'GC-42',
              active: true,
              createdAfter: DateTime(2026, 3, 5),
              createdBefore: DateTime(2026, 3, 20),
            ),
          ),
        );
        when(() => cubit.clearFilters()).thenAnswer((_) async {
          states.add(_loaded());
        });

        await tester.pumpWidget(_wrap(cubit));
        expect(find.text('GC-42'), findsOneWidget);

        await tester.tap(find.text('Clear'));
        await tester.pump();

        verify(() => cubit.clearFilters()).called(1);
        expect(find.text('GC-42'), findsNothing);
        expect(_selectedStatus(tester), {null});
        expect(_dateFieldText(tester, 'From'), isEmpty);
        expect(_dateFieldText(tester, 'To'), isEmpty);
      },
    );
  });

  group('Clear button with a pending search', () {
    testWidgets(
      'tapping Clear empties the search field even when the typed code was never applied',
      (tester) async {
        final states = StreamController<GiftCardsState>.broadcast();
        addTearDown(states.close);
        // Active only because of the status: code is null, Clear is enabled.
        whenListen(
          cubit,
          states.stream,
          initialState: _loaded(filter: const GiftCardFilter(active: true)),
        );
        when(() => cubit.clearFilters()).thenAnswer((_) async {
          states.add(_loaded());
        });

        await tester.pumpWidget(_wrap(cubit));
        // Typed but the 400 ms debounce has not fired: the cubit never
        // applied "abc" (setCode is a stub here).
        await tester.enterText(
          _inside<GiftCardsSearchBar>(find.byType(TextField)),
          'abc',
        );
        await tester.pump();
        expect(find.text('abc'), findsOneWidget);

        await tester.tap(find.text('Clear'));
        await tester.pump();

        verify(() => cubit.clearFilters()).called(1);
        expect(find.text('abc'), findsNothing);
        final field = tester.widget<TextField>(
          _inside<GiftCardsSearchBar>(find.byType(TextField)),
        );
        expect(field.controller?.text, isEmpty);
      },
    );
  });

  group('Clear button with typed dates', () {
    testWidgets(
      'tapping Clear empties the date fields even when the typed dates were never applied',
      (tester) async {
        final states = StreamController<GiftCardsState>.broadcast();
        addTearDown(states.close);
        whenListen(
          cubit,
          states.stream,
          initialState: _loaded(filter: const GiftCardFilter(active: true)),
        );
        when(() => cubit.clearFilters()).thenAnswer((_) async {
          states.add(_loaded());
        });

        await tester.pumpWidget(_wrap(cubit));
        // Incomplete text: the cubit never received it, state has no dates.
        await tester.enterText(_dateField('From'), '1203');
        await tester.enterText(_dateField('To'), '0504');
        await tester.pump();
        expect(_dateFieldText(tester, 'From'), '12.03');

        await tester.tap(find.text('Clear'));
        await tester.pump();

        expect(_dateFieldText(tester, 'From'), isEmpty);
        expect(_dateFieldText(tester, 'To'), isEmpty);
      },
    );
  });

  group('empty results', () {
    testWidgets(
      'shows "No gift cards yet." and no count nor pagination when unfiltered',
      (tester) async {
        when(() => cubit.state)
            .thenReturn(_loaded(items: 0, totalPages: 0, totalElements: 0));

        await tester.pumpWidget(_wrap(cubit));

        expect(find.text('No gift cards yet.'), findsOneWidget);
        expect(find.byType(ResultsCount), findsNothing);
        expect(find.byType(PaginationControls), findsNothing);
      },
    );

    testWidgets(
      'shows "No gift cards match your filters." and "0 gift cards found" with only a code filter',
      (tester) async {
        when(() => cubit.state).thenReturn(
          _loaded(
            items: 0,
            totalPages: 0,
            totalElements: 0,
            filter: const GiftCardFilter(code: 'zzz'),
          ),
        );

        await tester.pumpWidget(_wrap(cubit));

        expect(find.text('No gift cards match your filters.'), findsOneWidget);
        expect(find.text('No gift cards yet.'), findsNothing);
        expect(find.text('0 gift cards found'), findsOneWidget);
        expect(find.byType(PaginationControls), findsNothing);
      },
    );

    testWidgets(
      'shows "No gift cards match your filters." with only a status filter',
      (tester) async {
        when(() => cubit.state).thenReturn(
          _loaded(
            items: 0,
            totalPages: 0,
            totalElements: 0,
            filter: const GiftCardFilter(active: false),
          ),
        );

        await tester.pumpWidget(_wrap(cubit));

        expect(find.text('No gift cards match your filters.'), findsOneWidget);
        expect(find.text('0 gift cards found'), findsOneWidget);
      },
    );

    testWidgets(
      'shows "No gift cards match your filters." with only a date filter',
      (tester) async {
        when(() => cubit.state).thenReturn(
          _loaded(
            items: 0,
            totalPages: 0,
            totalElements: 0,
            filter: GiftCardFilter(createdAfter: DateTime(2026, 3, 1)),
          ),
        );

        await tester.pumpWidget(_wrap(cubit));

        expect(find.text('No gift cards match your filters.'), findsOneWidget);
        expect(find.text('0 gift cards found'), findsOneWidget);
      },
    );
  });

  group('results count and pagination', () {
    testWidgets('shows the total count, not the number of cards on the page', (
      tester,
    ) async {
      when(() => cubit.state)
          .thenReturn(_loaded(items: 2, totalPages: 21, totalElements: 42));

      await tester.pumpWidget(_wrap(cubit));

      expect(find.text('42 gift cards'), findsOneWidget);
    });

    testWidgets('shows the "found" count when a filter is active', (
      tester,
    ) async {
      when(() => cubit.state).thenReturn(
        _loaded(
          items: 2,
          totalElements: 3,
          filter: const GiftCardFilter(active: true),
        ),
      );

      await tester.pumpWidget(_wrap(cubit));

      expect(find.text('3 gift cards found'), findsOneWidget);
    });

    testWidgets('pagination reflects the page count of the filtered result', (
      tester,
    ) async {
      when(() => cubit.state).thenReturn(
        _loaded(
          items: 2,
          totalPages: 2,
          totalElements: 22,
          filter: const GiftCardFilter(active: true),
        ),
      );

      await tester.pumpWidget(_wrap(cubit));

      final pagination = tester.widget<PaginationControls>(
        find.byType(PaginationControls),
      );
      expect(pagination.totalPages, 2);
      expect(_inside<PaginationControls>(find.text('1')), findsOneWidget);
      expect(_inside<PaginationControls>(find.text('2')), findsOneWidget);
      expect(_inside<PaginationControls>(find.text('3')), findsNothing);
    });

    testWidgets('a single filtered page shows one page button and no next', (
      tester,
    ) async {
      when(() => cubit.state).thenReturn(
        _loaded(
          items: 2,
          totalElements: 2,
          filter: const GiftCardFilter(active: true),
        ),
      );

      await tester.pumpWidget(_wrap(cubit));

      expect(_inside<PaginationControls>(find.text('1')), findsOneWidget);
      expect(_inside<PaginationControls>(find.text('2')), findsNothing);
      final next = tester.widget<IconButton>(
        find.widgetWithIcon(IconButton, Icons.chevron_right),
      );
      expect(next.onPressed, isNull);
    });

    testWidgets(
      'selecting a page from the pagination controls requests it, keeping the filter in the cubit',
      (tester) async {
        when(() => cubit.state).thenReturn(
          _loaded(
            totalPages: 3,
            totalElements: 41,
            filter: const GiftCardFilter(code: 'abc'),
          ),
        );

        await tester.pumpWidget(_wrap(cubit));
        await tester.tap(find.byIcon(Icons.chevron_right));

        verify(() => cubit.loadPage(1)).called(1);
      },
    );
  });

  group('failure', () {
    testWidgets(
      'shows the failure message and a Retry button on GiftCardsFailure',
      (tester) async {
        when(() => cubit.state).thenReturn(
          const GiftCardsState.failure('Could not reach the server.'),
        );

        await tester.pumpWidget(_wrap(cubit));

        expect(find.text('Could not reach the server.'), findsOneWidget);
        expect(find.text('Retry'), findsOneWidget);
      },
    );

    testWidgets('shows the error message and Retry with an active filter', (
      tester,
    ) async {
      when(() => cubit.state).thenReturn(
        const GiftCardsState.failure(
          'Could not reach the server.',
          filter: GiftCardFilter(active: true),
        ),
      );

      await tester.pumpWidget(_wrap(cubit));

      expect(find.text('Could not reach the server.'), findsOneWidget);
      expect(find.text('Retry'), findsOneWidget);
      expect(
        tester.widget<ButtonStyleButton>(_clearButton()).onPressed,
        isNotNull,
      );
    });

    testWidgets('tapping Retry calls cubit.retry()', (tester) async {
      when(() => cubit.state).thenReturn(
        const GiftCardsState.failure(
          'Could not reach the server.',
          filter: GiftCardFilter(active: true),
        ),
      );

      await tester.pumpWidget(_wrap(cubit));
      await tester.tap(find.text('Retry'));

      verify(() => cubit.retry()).called(1);
      // Only the initial load on open: Retry no longer goes through loadPage.
      verify(() => cubit.loadPage(0)).called(1);
    });
  });
}
