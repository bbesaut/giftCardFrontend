import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gift_card_front/features/gift_cards/presentation/widgets/pagination_controls.dart';

Widget _wrap(Widget child) {
  return MaterialApp(home: Scaffold(body: child));
}

void main() {
  testWidgets('shows a button for each page when there are few pages', (
    tester,
  ) async {
    await tester.pumpWidget(
      _wrap(
        PaginationControls(
          currentPage: 0,
          totalPages: 3,
          hasPrevious: false,
          hasNext: true,
          onPageSelected: (_) {},
        ),
      ),
    );

    expect(find.text('1'), findsOneWidget);
    expect(find.text('2'), findsOneWidget);
    expect(find.text('3'), findsOneWidget);
  });

  testWidgets('disables the previous arrow on the first page', (tester) async {
    await tester.pumpWidget(
      _wrap(
        PaginationControls(
          currentPage: 0,
          totalPages: 3,
          hasPrevious: false,
          hasNext: true,
          onPageSelected: (_) {},
        ),
      ),
    );

    final previousButton = tester.widget<IconButton>(
      find.widgetWithIcon(IconButton, Icons.chevron_left),
    );
    expect(previousButton.onPressed, isNull);
  });

  testWidgets('disables the next arrow on the last page', (tester) async {
    await tester.pumpWidget(
      _wrap(
        PaginationControls(
          currentPage: 2,
          totalPages: 3,
          hasPrevious: true,
          hasNext: false,
          onPageSelected: (_) {},
        ),
      ),
    );

    final nextButton = tester.widget<IconButton>(
      find.widgetWithIcon(IconButton, Icons.chevron_right),
    );
    expect(nextButton.onPressed, isNull);
  });

  testWidgets('tapping the next arrow selects currentPage + 1', (tester) async {
    int? selected;
    await tester.pumpWidget(
      _wrap(
        PaginationControls(
          currentPage: 0,
          totalPages: 3,
          hasPrevious: false,
          hasNext: true,
          onPageSelected: (page) => selected = page,
        ),
      ),
    );

    await tester.tap(find.byIcon(Icons.chevron_right));

    expect(selected, 1);
  });

  testWidgets('tapping page number "3" selects 0-indexed page 2', (
    tester,
  ) async {
    int? selected;
    await tester.pumpWidget(
      _wrap(
        PaginationControls(
          currentPage: 0,
          totalPages: 3,
          hasPrevious: false,
          hasNext: true,
          onPageSelected: (page) => selected = page,
        ),
      ),
    );

    await tester.tap(find.text('3'));

    expect(selected, 2);
  });

  testWidgets(
    'only shows a window of page numbers around the current page when there are many pages',
    (tester) async {
      await tester.pumpWidget(
        _wrap(
          PaginationControls(
            currentPage: 10,
            totalPages: 20,
            hasPrevious: true,
            hasNext: true,
            onPageSelected: (_) {},
          ),
        ),
      );

      expect(find.text('1'), findsNothing);
      expect(find.text('20'), findsNothing);
      expect(find.text('11'), findsOneWidget);
    },
  );
}
