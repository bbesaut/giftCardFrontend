import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gift_card_front/features/gift_cards/presentation/widgets/results_count.dart';

Widget _wrap(Widget child) {
  return MaterialApp(home: Scaffold(body: child));
}

void main() {
  testWidgets('shows "42 gift cards" when unfiltered', (tester) async {
    await tester.pumpWidget(
      _wrap(const ResultsCount(totalElements: 42, filtered: false)),
    );

    expect(find.text('42 gift cards'), findsOneWidget);
  });

  testWidgets('shows "1 gift card" in the singular when unfiltered', (
    tester,
  ) async {
    await tester.pumpWidget(
      _wrap(const ResultsCount(totalElements: 1, filtered: false)),
    );

    expect(find.text('1 gift card'), findsOneWidget);
  });

  testWidgets('shows "3 gift cards found" when filtered', (tester) async {
    await tester.pumpWidget(
      _wrap(const ResultsCount(totalElements: 3, filtered: true)),
    );

    expect(find.text('3 gift cards found'), findsOneWidget);
  });

  testWidgets('shows "1 gift card found" in the singular when filtered', (
    tester,
  ) async {
    await tester.pumpWidget(
      _wrap(const ResultsCount(totalElements: 1, filtered: true)),
    );

    expect(find.text('1 gift card found'), findsOneWidget);
  });

  testWidgets('shows "0 gift cards found" when filtered with no result', (
    tester,
  ) async {
    await tester.pumpWidget(
      _wrap(const ResultsCount(totalElements: 0, filtered: true)),
    );

    expect(find.text('0 gift cards found'), findsOneWidget);
  });
}
