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
  testWidgets(
    'shows the amount and the formatted expiration and creation dates',
    (tester) async {
      await tester.pumpWidget(
        _wrap(
          GiftCard(
            code: 'GC-FINOVAGO-DEMO-001',
            amount: 100,
            active: true,
            expirationDate: DateTime(2025, 12, 31),
            createdAt: DateTime(2025, 1, 15),
          ),
        ),
      );

      expect(find.text('100.00 \$'), findsOneWidget);
      expect(find.text('Expiration date'), findsOneWidget);
      expect(find.text('31.12.2025'), findsOneWidget);
      expect(find.text('Created at'), findsOneWidget);
      expect(find.text('15.01.2025'), findsOneWidget);
    },
  );

  testWidgets('shows an "Active" badge for an active card', (tester) async {
    await tester.pumpWidget(
      _wrap(
        GiftCard(
          code: 'GC-FINOVAGO-DEMO-001',
          amount: 50,
          active: true,
          expirationDate: DateTime(2025, 12, 31),
          createdAt: DateTime(2025, 1, 15),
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
          createdAt: DateTime(2025, 1, 15),
        ),
      ),
    );

    expect(find.text('Inactive'), findsOneWidget);
    expect(find.text('Active'), findsNothing);
  });
}
