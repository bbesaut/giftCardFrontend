import 'package:flutter_test/flutter_test.dart';
import 'package:gift_card_front/features/gift_cards/data/dtos/gift_card_page_dto.dart';

void main() {
  test(
    'fromJson parses the backend PagedResponse envelope and its nested content',
    () {
      final dto = GiftCardPageDto.fromJson({
        'content': [
          {
            'giftCardCode': 'GC-FINOVAGO-DEMO-001',
            'balance': 100.0,
            'active': true,
            'expirationDate': '2025-12-31',
            'createdAt': '2025-01-15T10:30:00Z',
          },
        ],
        'page': 0,
        'size': 20,
        'totalElements': 1,
        'totalPages': 1,
      });

      expect(dto.content, hasLength(1));
      expect(dto.content.single.giftCardCode, 'GC-FINOVAGO-DEMO-001');
      expect(dto.page, 0);
      expect(dto.totalPages, 1);
    },
  );

  test('fromJson parses an empty content list', () {
    final dto = GiftCardPageDto.fromJson({
      'content': [],
      'page': 0,
      'size': 20,
      'totalElements': 0,
      'totalPages': 0,
    });

    expect(dto.content, isEmpty);
    expect(dto.totalPages, 0);
  });
}
