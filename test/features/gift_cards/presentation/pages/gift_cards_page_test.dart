import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gift_card_front/features/gift_cards/domain/entities/gift_card.dart';
import 'package:gift_card_front/features/gift_cards/domain/entities/gift_card_page.dart';
import 'package:gift_card_front/features/gift_cards/presentation/cubit/gift_cards_cubit.dart';
import 'package:gift_card_front/features/gift_cards/presentation/cubit/gift_cards_state.dart';
import 'package:gift_card_front/features/gift_cards/presentation/pages/gift_cards_page.dart';
import 'package:gift_card_front/features/gift_cards/presentation/widgets/gift_card_list_item.dart';
import 'package:gift_card_front/features/gift_cards/presentation/widgets/pagination_controls.dart';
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

void main() {
  late _MockGiftCardsCubit cubit;

  setUp(() {
    cubit = _MockGiftCardsCubit();
    when(() => cubit.loadPage(any())).thenAnswer((_) async {});
  });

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

  testWidgets('shows one GiftCardListItem per card plus pagination controls', (
    tester,
  ) async {
    when(() => cubit.state).thenReturn(
      GiftCardsState.loaded(
        GiftCardPage(
          items: [
            GiftCard(
              code: 'GC-FINOVAGO-DEMO-001',
              amount: 100,
              active: true,
              expirationDate: DateTime(2025, 12, 31),
              createdAt: DateTime(2025, 1, 15),
            ),
            GiftCard(
              code: 'GC-FINOVAGO-DEMO-002',
              amount: 50,
              active: false,
              expirationDate: DateTime(2026, 6, 30),
              createdAt: DateTime(2025, 2, 20),
            ),
          ],
          page: 0,
          totalPages: 2,
          hasPrevious: false,
          hasNext: true,
        ),
      ),
    );

    await tester.pumpWidget(_wrap(cubit));

    expect(find.byType(GiftCardListItem), findsNWidgets(2));
    expect(find.byType(PaginationControls), findsOneWidget);
  });

  testWidgets(
    'shows an empty message and no pagination when there are no cards',
    (tester) async {
      when(() => cubit.state).thenReturn(
        const GiftCardsState.loaded(
          GiftCardPage(
            items: [],
            page: 0,
            totalPages: 0,
            hasPrevious: false,
            hasNext: false,
          ),
        ),
      );

      await tester.pumpWidget(_wrap(cubit));

      expect(find.text('No gift cards yet.'), findsOneWidget);
      expect(find.byType(PaginationControls), findsNothing);
    },
  );

  testWidgets(
    'shows the failure message and a Retry button on GiftCardsFailure',
    (tester) async {
      when(
        () => cubit.state,
      ).thenReturn(const GiftCardsState.failure('Could not reach the server.'));

      await tester.pumpWidget(_wrap(cubit));

      expect(find.text('Could not reach the server.'), findsOneWidget);
      expect(find.text('Retry'), findsOneWidget);
    },
  );

  testWidgets('tapping Retry reloads the page the user was on', (tester) async {
    when(
      () => cubit.state,
    ).thenReturn(const GiftCardsState.failure('Could not reach the server.'));

    await tester.pumpWidget(_wrap(cubit));
    // The initial load (page 0) already happened on open.
    await tester.tap(find.text('Retry'));

    verify(() => cubit.loadPage(0)).called(2);
  });

  testWidgets('selecting a page from the pagination controls requests it', (
    tester,
  ) async {
    when(() => cubit.state).thenReturn(
      GiftCardsState.loaded(
        GiftCardPage(
          items: [
            GiftCard(
              code: 'GC-FINOVAGO-DEMO-001',
              amount: 100,
              active: true,
              expirationDate: DateTime(2025, 12, 31),
              createdAt: DateTime(2025, 1, 15),
            ),
          ],
          page: 0,
          totalPages: 3,
          hasPrevious: false,
          hasNext: true,
        ),
      ),
    );

    await tester.pumpWidget(_wrap(cubit));
    await tester.tap(find.byIcon(Icons.chevron_right));

    verify(() => cubit.loadPage(1)).called(1);
  });
}
