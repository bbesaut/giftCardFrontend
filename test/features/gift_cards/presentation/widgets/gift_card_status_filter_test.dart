import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gift_card_front/features/gift_cards/presentation/widgets/gift_card_status_filter.dart';

Widget _wrap(Widget child) {
  return MaterialApp(home: Scaffold(body: child));
}

Set<bool?> _selected(WidgetTester tester) {
  return tester
      .widget<SegmentedButton<bool?>>(find.byType(SegmentedButton<bool?>))
      .selected;
}

void main() {
  testWidgets('shows the All, Active and Inactive segments', (tester) async {
    await tester.pumpWidget(
      _wrap(GiftCardStatusFilter(active: null, onChanged: (_) {})),
    );

    expect(find.text('All'), findsOneWidget);
    expect(find.text('Active'), findsOneWidget);
    expect(find.text('Inactive'), findsOneWidget);
  });

  testWidgets('selects All when active is null', (tester) async {
    await tester.pumpWidget(
      _wrap(GiftCardStatusFilter(active: null, onChanged: (_) {})),
    );

    expect(_selected(tester), {null});
  });

  testWidgets('selects Active when active is true', (tester) async {
    await tester.pumpWidget(
      _wrap(GiftCardStatusFilter(active: true, onChanged: (_) {})),
    );

    expect(_selected(tester), {true});
  });

  testWidgets('selects Inactive when active is false', (tester) async {
    await tester.pumpWidget(
      _wrap(GiftCardStatusFilter(active: false, onChanged: (_) {})),
    );

    expect(_selected(tester), {false});
  });

  testWidgets('tapping Active calls onChanged with true', (tester) async {
    final changes = <bool?>[];
    await tester.pumpWidget(
      _wrap(GiftCardStatusFilter(active: null, onChanged: changes.add)),
    );

    await tester.tap(find.text('Active'));

    expect(changes, [true]);
  });

  testWidgets('tapping Inactive calls onChanged with false', (tester) async {
    final changes = <bool?>[];
    await tester.pumpWidget(
      _wrap(GiftCardStatusFilter(active: null, onChanged: changes.add)),
    );

    await tester.tap(find.text('Inactive'));

    expect(changes, [false]);
  });

  testWidgets('tapping All calls onChanged with null', (tester) async {
    final changes = <bool?>[];
    await tester.pumpWidget(
      _wrap(GiftCardStatusFilter(active: true, onChanged: changes.add)),
    );

    await tester.tap(find.text('All'));

    expect(changes, [null]);
  });
}
