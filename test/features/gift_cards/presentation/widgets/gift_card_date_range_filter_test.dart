import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gift_card_front/features/gift_cards/presentation/widgets/gift_card_date_range_filter.dart';

/// Placeholder shown on the button while no date is selected.
const _placeholder = 'Creation date';

Widget _wrap(Widget child) {
  return MaterialApp(home: Scaffold(body: child));
}

/// The widget's button, whatever Material button flavor it is built with.
Finder _button() {
  return find.descendant(
    of: find.byType(GiftCardDateRangeFilter),
    matching: find.byWidgetPredicate((widget) => widget is ButtonStyleButton),
  );
}

void main() {
  testWidgets('shows the placeholder label when no range is selected', (
    tester,
  ) async {
    await tester.pumpWidget(
      _wrap(
        GiftCardDateRangeFilter(
          createdAfter: null,
          createdBefore: null,
          onChanged: (_) {},
        ),
      ),
    );

    expect(find.text(_placeholder), findsOneWidget);
  });

  testWidgets('shows both dates when a range is selected', (tester) async {
    await tester.pumpWidget(
      _wrap(
        GiftCardDateRangeFilter(
          createdAfter: DateTime(2026, 3, 5),
          createdBefore: DateTime(2027, 4, 17),
          onChanged: (_) {},
        ),
      ),
    );

    expect(find.text(_placeholder), findsNothing);
    expect(find.textContaining('2026'), findsOneWidget);
    expect(find.textContaining('2027'), findsOneWidget);
  });

  testWidgets('shows only the start date when createdBefore is null', (
    tester,
  ) async {
    await tester.pumpWidget(
      _wrap(
        GiftCardDateRangeFilter(
          createdAfter: DateTime(2026, 3, 5),
          createdBefore: null,
          onChanged: (_) {},
        ),
      ),
    );

    expect(find.text(_placeholder), findsNothing);
    expect(find.textContaining('2026'), findsOneWidget);
  });

  testWidgets('tapping the button opens the date range picker', (tester) async {
    await tester.pumpWidget(
      _wrap(
        GiftCardDateRangeFilter(
          createdAfter: null,
          createdBefore: null,
          onChanged: (_) {},
        ),
      ),
    );

    await tester.tap(_button());
    await tester.pumpAndSettle();

    expect(find.byType(DateRangePickerDialog), findsOneWidget);
  });

  testWidgets('confirming the picker calls onChanged with the picked range', (
    tester,
  ) async {
    final changes = <DateTimeRange?>[];
    await tester.pumpWidget(
      _wrap(
        GiftCardDateRangeFilter(
          createdAfter: DateTime(2026, 3, 5),
          createdBefore: DateTime(2026, 3, 20),
          onChanged: changes.add,
        ),
      ),
    );

    await tester.tap(_button());
    await tester.pumpAndSettle();
    await tester.tap(find.text('10').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('12').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(changes, [
      DateTimeRange(start: DateTime(2026, 3, 10), end: DateTime(2026, 3, 12)),
    ]);
  });

  testWidgets('cancelling the picker does not call onChanged', (tester) async {
    final changes = <DateTimeRange?>[];
    await tester.pumpWidget(
      _wrap(
        GiftCardDateRangeFilter(
          createdAfter: DateTime(2026, 3, 5),
          createdBefore: DateTime(2026, 3, 20),
          onChanged: changes.add,
        ),
      ),
    );

    await tester.tap(_button());
    await tester.pumpAndSettle();
    await tester.tap(find.byType(CloseButton));
    await tester.pumpAndSettle();

    expect(find.byType(DateRangePickerDialog), findsNothing);
    expect(changes, isEmpty);
  });

  testWidgets('the picker opens on the current range', (tester) async {
    await tester.pumpWidget(
      _wrap(
        GiftCardDateRangeFilter(
          createdAfter: DateTime(2026, 3, 5),
          createdBefore: DateTime(2026, 3, 20),
          onChanged: (_) {},
        ),
      ),
    );

    await tester.tap(_button());
    await tester.pumpAndSettle();

    final picker = tester.widget<DateRangePickerDialog>(
      find.byType(DateRangePickerDialog),
    );
    expect(picker.initialDateRange?.start, DateTime(2026, 3, 5));
    expect(picker.initialDateRange?.end, DateTime(2026, 3, 20));
  });
}
