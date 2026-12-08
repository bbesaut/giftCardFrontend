import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gift_card_front/features/gift_cards/domain/entities/gift_card.dart';
import 'package:gift_card_front/features/gift_cards/presentation/widgets/gift_card_list_item.dart';

Widget _wrap(GiftCard giftCard) {
  return MaterialApp(
    home: Scaffold(body: GiftCardListItem(giftCard: giftCard)),
  );
}

void main() {
  testWidgets('shows the amount and the formatted expiration date', (
    tester,
  ) async {
    await tester.pumpWidget(
      _wrap(
        GiftCard(
          code: 'GC-FINOVAGO-DEMO-001',
          amount: 100,
          active: true,
          expirationDate: DateTime(2025, 12, 31),
        ),
      ),
    );

    expect(find.text('100.00 \$'), findsOneWidget);
    expect(find.text('Expiration date'), findsOneWidget);
    expect(find.text('12/31/2025'), findsOneWidget);
  });

  testWidgets('shows an "Active" badge for an active card', (tester) async {
    await tester.pumpWidget(
      _wrap(
        GiftCard(
          code: 'GC-FINOVAGO-DEMO-001',
          amount: 50,
          active: true,
          expirationDate: DateTime(2025, 12, 31),
        ),
      ),
    );

    expect(find.text('Active'), findsOneWidget);
    expect(find.text('Inactive'), findsNothing);
  });

  testWidgets('shows an "Inactive" badge for a deactivated card', (
    tester,
  ) async {
    await tester.pumpWidget(
      _wrap(
        GiftCard(
          code: 'GC-FINOVAGO-DEMO-002',
          amount: 50,
          active: false,
          expirationDate: DateTime(2025, 12, 31),
        ),
      ),
    );

    expect(find.text('Inactive'), findsOneWidget);
    expect(find.text('Active'), findsNothing);
  });

  testWidgets('shows the code masked after its first characters by default', (
    tester,
  ) async {
    await tester.pumpWidget(
      _wrap(
        GiftCard(
          code: 'GC-FINOVAGO-DEMO-001',
          amount: 50,
          active: true,
          expirationDate: DateTime(2025, 12, 31),
        ),
      ),
    );

    expect(find.text('GC-FIN••••••'), findsOneWidget);
    expect(find.text('GC-FINOVAGO-DEMO-001'), findsNothing);
    expect(find.text('Show'), findsOneWidget);
  });

  testWidgets('tapping "Show" reveals the full code', (tester) async {
    await tester.pumpWidget(
      _wrap(
        GiftCard(
          code: 'GC-FINOVAGO-DEMO-001',
          amount: 50,
          active: true,
          expirationDate: DateTime(2025, 12, 31),
        ),
      ),
    );

    await tester.tap(find.text('Show'));
    await tester.pump();

    expect(find.text('GC-FINOVAGO-DEMO-001'), findsOneWidget);
    expect(find.text('GC-FIN••••••'), findsNothing);
    expect(find.text('Hide'), findsOneWidget);
  });

  testWidgets('tapping "Hide" after revealing masks the code again', (
    tester,
  ) async {
    await tester.pumpWidget(
      _wrap(
        GiftCard(
          code: 'GC-FINOVAGO-DEMO-001',
          amount: 50,
          active: true,
          expirationDate: DateTime(2025, 12, 31),
        ),
      ),
    );

    await tester.tap(find.text('Show'));
    await tester.pump();
    await tester.tap(find.text('Hide'));
    await tester.pump();

    expect(find.text('GC-FIN••••••'), findsOneWidget);
    expect(find.text('Show'), findsOneWidget);
  });
}
