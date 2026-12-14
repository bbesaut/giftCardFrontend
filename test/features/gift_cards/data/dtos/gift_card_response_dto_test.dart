import 'package:flutter_test/flutter_test.dart';
import 'package:gift_card_front/features/gift_cards/data/dtos/gift_card_response_dto.dart';

void main() {
  test('fromJson parses the backend GiftCardResponse shape', () {
    final dto = GiftCardResponseDto.fromJson({
      'giftCardCode': 'GC-FINOVAGO-DEMO-001',
      'balance': 100,
      'active': true,
      'expirationDate': '2025-12-31',
      'createdAt': '2025-01-15T10:30:00Z',
      // Extra backend field this feature doesn't use - must be ignored, not
      // cause a parse failure.
      'merchantId': 7,
    });

    expect(dto.giftCardCode, 'GC-FINOVAGO-DEMO-001');
    expect(dto.balance, 100.0);
    expect(dto.active, isTrue);
    expect(dto.expirationDate, DateTime.parse('2025-12-31'));
    expect(dto.createdAt, DateTime.parse('2025-01-15T10:30:00Z'));
  });
}
