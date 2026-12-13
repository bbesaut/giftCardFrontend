import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gift_card_front/features/gift_cards/presentation/widgets/gift_cards_search_bar.dart';

Widget _wrap(Widget child) {
  return MaterialApp(home: Scaffold(body: child));
}

void main() {
  testWidgets('shows a text field with the "Search by code" hint', (
    tester,
  ) async {
    await tester.pumpWidget(
      _wrap(GiftCardsSearchBar(code: '', onChanged: (_) {})),
    );

    expect(find.byType(TextField), findsOneWidget);
    expect(find.text('Search by code'), findsOneWidget);
  });

  testWidgets(
    'keeps a visible "Search by code" label once the user has typed',
    (tester) async {
      await tester.pumpWidget(
        _wrap(GiftCardsSearchBar(code: '', onChanged: (_) {})),
      );

      await tester.enterText(find.byType(TextField), 'GC-42');
      await tester.pump();

      final field = tester.widget<TextField>(find.byType(TextField));
      expect(field.decoration?.labelText, 'Search by code');
      expect(find.text('Search by code'), findsOneWidget);
    },
  );

  testWidgets('typing calls onChanged with the typed text', (tester) async {
    final typed = <String>[];
    await tester.pumpWidget(
      _wrap(GiftCardsSearchBar(code: '', onChanged: typed.add)),
    );

    await tester.enterText(find.byType(TextField), 'GC-42');

    expect(typed, ['GC-42']);
  });

  testWidgets('shows the initial code in the field', (tester) async {
    await tester.pumpWidget(
      _wrap(GiftCardsSearchBar(code: 'GC-42', onChanged: (_) {})),
    );

    expect(find.text('GC-42'), findsOneWidget);
  });

  testWidgets('clears the text when the code is reset externally', (
    tester,
  ) async {
    await tester.pumpWidget(
      _wrap(GiftCardsSearchBar(code: 'GC-42', onChanged: (_) {})),
    );
    expect(find.text('GC-42'), findsOneWidget);

    await tester.pumpWidget(
      _wrap(GiftCardsSearchBar(code: '', onChanged: (_) {})),
    );

    expect(find.text('GC-42'), findsNothing);
    final field = tester.widget<TextField>(find.byType(TextField));
    expect(field.controller?.text, isEmpty);
  });

  testWidgets(
    'keeps the typed text when the parent rebuilds with the same code',
    (tester) async {
      await tester.pumpWidget(
        _wrap(GiftCardsSearchBar(code: '', onChanged: (_) {})),
      );
      await tester.enterText(find.byType(TextField), 'GC-42');

      // The cubit has not applied the debounced code yet: the parent rebuilds
      // with the old value and must not wipe what the user typed.
      await tester.pumpWidget(
        _wrap(GiftCardsSearchBar(code: '', onChanged: (_) {})),
      );

      expect(find.text('GC-42'), findsOneWidget);
    },
  );
}
