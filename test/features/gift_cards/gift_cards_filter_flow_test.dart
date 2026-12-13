import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gift_card_front/core/network/dio_client.dart';
import 'package:gift_card_front/features/gift_cards/data/datasources/gift_card_api_client.dart';
import 'package:gift_card_front/features/gift_cards/data/repositories/gift_card_repository_impl.dart';
import 'package:gift_card_front/features/gift_cards/presentation/cubit/gift_cards_cubit.dart';
import 'package:gift_card_front/features/gift_cards/presentation/pages/gift_cards_page.dart';
import 'package:gift_card_front/features/gift_cards/presentation/widgets/gift_card_date_range_filter.dart';
import 'package:gift_card_front/features/gift_cards/presentation/widgets/gift_card_list_item.dart';
import 'package:gift_card_front/features/gift_cards/presentation/widgets/gift_card_status_filter.dart';
import 'package:gift_card_front/features/gift_cards/presentation/widgets/gift_cards_search_bar.dart';
import 'package:mocktail/mocktail.dart';

// Multi-layer widget test (not a real `integration_test`: no device, no
// backend). Only the HTTP transport is faked: an in-memory backend that honors the
// real query params (page, size, active, code, createdAfter/createdBefore).
// Everything above it - DTOs, GiftCardApiClient, GiftCardRepositoryImpl,
// GiftCardsCubit, GiftCardsPage and its widgets - is the real production
// code, wired like service_locator.dart does it.
class _MockHttpClientAdapter extends Mock implements HttpClientAdapter {}

class _FakeCard {
  _FakeCard({required this.index, required this.createdAt});

  final int index;
  final DateTime createdAt;

  bool get active => index.isEven;
  String get code => index % 3 == 0 ? 'ALPHA-$index' : 'BETA-$index';
  String get createdDay => _formatDay(createdAt);

  Map<String, dynamic> toJson() => {
    'giftCardCode': code,
    'balance': 10.0 + index,
    'active': active,
    'expirationDate': '2030-12-31',
    'createdAt': createdAt.toIso8601String(),
  };
}

String _formatDay(DateTime date) {
  final month = date.month.toString().padLeft(2, '0');
  final day = date.day.toString().padLeft(2, '0');
  return '${date.year}-$month-$day';
}

void main() {
  const pageSize = 20;

  late _MockHttpClientAdapter adapter;
  late GiftCardsCubit cubit;
  late List<_FakeCard> cards;
  late List<Map<String, dynamic>> requests;
  // Fixed in the past so the run never depends on today's date: the date
  // picker caps selectable days at now.
  final baseDay = DateTime(2025, 1, 1);

  setUpAll(() {
    registerFallbackValue(RequestOptions(path: ''));
  });

  setUp(() {
    // 45 cards, two per day starting on the fixed base day:
    // ALPHA codes on every 3rd card, active on every even card.
    cards = List.generate(
      45,
      (i) => _FakeCard(
        index: i,
        createdAt: DateTime(
          baseDay.year,
          baseDay.month,
          baseDay.day + i ~/ 2,
          12,
        ),
      ),
    );
    requests = [];

    adapter = _MockHttpClientAdapter();
    when(() => adapter.fetch(any(), any(), any())).thenAnswer((invocation) {
      final options = invocation.positionalArguments[0] as RequestOptions;
      final query = options.queryParameters;
      requests.add(Map<String, dynamic>.of(query));

      final code = query['code']?.toString().toLowerCase();
      final active = query['active']?.toString();
      final after = query['createdAfter']?.toString();
      final before = query['createdBefore']?.toString();

      final matching = cards.where((card) {
        if (code != null && !card.code.toLowerCase().contains(code)) {
          return false;
        }
        if (active != null && card.active.toString() != active) return false;
        if (after != null && card.createdDay.compareTo(after) < 0) return false;
        if (before != null && card.createdDay.compareTo(before) > 0) {
          return false;
        }
        return true;
      }).toList()..sort((a, b) => b.index.compareTo(a.index));

      final page = int.parse('${query['page']}');
      final content = matching.skip(page * pageSize).take(pageSize);
      return Future.value(
        ResponseBody.fromString(
          jsonEncode({
            'content': content.map((card) => card.toJson()).toList(),
            'page': page,
            'size': pageSize,
            'totalElements': matching.length,
            'totalPages': (matching.length / pageSize).ceil(),
          }),
          200,
          headers: {
            Headers.contentTypeHeader: [Headers.jsonContentType],
          },
        ),
      );
    });

    final dio = createDioClient()..httpClientAdapter = adapter;
    cubit = GiftCardsCubit(GiftCardRepositoryImpl(GiftCardApiClient(dio)));
  });

  tearDown(() => cubit.close());

  Future<void> openPage(WidgetTester tester) async {
    tester.view.physicalSize = const Size(900, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: BlocProvider<GiftCardsCubit>.value(
            value: cubit,
            child: const GiftCardsPage(),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> search(WidgetTester tester, String code) async {
    await tester.enterText(
      find.descendant(
        of: find.byType(GiftCardsSearchBar),
        matching: find.byType(TextField),
      ),
      code,
    );
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
  }

  Future<void> selectStatus(WidgetTester tester, String label) async {
    await tester.tap(
      find.descendant(
        of: find.byType(GiftCardStatusFilter),
        matching: find.text(label),
      ),
    );
    await tester.pumpAndSettle();
  }

  /// Picks [baseDay] (2025-01-01) as a one-day range.
  Future<void> pickBaseDay(WidgetTester tester) async {
    await tester.tap(
      find.descendant(
        of: find.byType(GiftCardDateRangeFilter),
        matching: find.byWidgetPredicate(
          (widget) => widget is ButtonStyleButton,
        ),
      ),
    );
    await tester.pumpAndSettle();
    // The calendar opens on the current month: switch to the text entry mode
    // and type the dates, which does not depend on today's date.
    await tester.tap(find.byIcon(Icons.edit_outlined));
    await tester.pumpAndSettle();
    const typedDay = '01/01/2025';
    final fields = find.descendant(
      of: find.byType(DateRangePickerDialog),
      matching: find.byType(TextField),
    );
    await tester.enterText(fields.at(0), typedDay);
    await tester.enterText(fields.at(1), typedDay);
    await tester.pumpAndSettle();
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
  }

  testWidgets('shows the whole list with its total count on open', (
    tester,
  ) async {
    await openPage(tester);

    expect(find.text('45 gift cards'), findsOneWidget);
    expect(requests.single, {
      'page': 0,
      'size': pageSize,
      'sortBy': 'CREATED_AT',
      'sortDirection': 'DESC',
    });
  });

  testWidgets(
    'searching by code sends the code after the debounce and narrows the list',
    (tester) async {
      await openPage(tester);

      await tester.enterText(
        find.descendant(
          of: find.byType(GiftCardsSearchBar),
          matching: find.byType(TextField),
        ),
        'alpha',
      );
      await tester.pump(const Duration(milliseconds: 399));
      expect(requests, hasLength(1), reason: 'still debouncing');

      await tester.pump(const Duration(milliseconds: 1));
      await tester.pumpAndSettle();

      expect(requests, hasLength(2));
      expect(requests.last['code'], 'alpha');
      expect(requests.last['page'], 0);
      expect(find.text('15 gift cards found'), findsOneWidget);
    },
  );

  testWidgets('filtering by status sends active and narrows the list', (
    tester,
  ) async {
    await openPage(tester);

    await selectStatus(tester, 'Inactive');

    expect(requests.last['active'].toString(), 'false');
    expect(find.text('22 gift cards found'), findsOneWidget);
  });

  testWidgets('picking dates sends both dates and narrows the list', (
    tester,
  ) async {
    await openPage(tester);

    await pickBaseDay(tester);

    final day = _formatDay(baseDay);
    expect(requests.last['createdAfter'], day);
    expect(requests.last['createdBefore'], day);
    expect(find.text('2 gift cards found'), findsOneWidget);
    expect(find.byType(GiftCardListItem), findsNWidgets(2));
  });

  testWidgets('combining a code and a status narrows the list further', (
    tester,
  ) async {
    await openPage(tester);

    await search(tester, 'alpha');
    await selectStatus(tester, 'Inactive');

    expect(requests.last['code'], 'alpha');
    expect(requests.last['active'].toString(), 'false');
    expect(find.text('7 gift cards found'), findsOneWidget);
  });

  testWidgets('changing a filter while on page 3 goes back to page 0', (
    tester,
  ) async {
    await openPage(tester);
    await tester.tap(find.byIcon(Icons.chevron_right));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.chevron_right));
    await tester.pumpAndSettle();
    expect(requests.last['page'], 2);

    await selectStatus(tester, 'Inactive');

    expect(requests.last['page'], 0);
    expect(requests.last['active'].toString(), 'false');
  });

  testWidgets('Clear returns to the full unfiltered list', (tester) async {
    await openPage(tester);
    await search(tester, 'alpha');
    await selectStatus(tester, 'Inactive');
    await pickBaseDay(tester);
    expect(find.text('45 gift cards'), findsNothing);

    await tester.tap(find.text('Clear'));
    await tester.pumpAndSettle();

    expect(requests.last, {
      'page': 0,
      'size': pageSize,
      'sortBy': 'CREATED_AT',
      'sortDirection': 'DESC',
    });
    expect(find.text('45 gift cards'), findsOneWidget);
    expect(find.text('alpha'), findsNothing);
  });
}
