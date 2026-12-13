import 'package:flutter_test/flutter_test.dart';
import 'package:gift_card_front/features/gift_cards/domain/entities/gift_card_filter.dart';

void main() {
  test('empty has no code, no active flag and no dates', () {
    const filter = GiftCardFilter.empty;

    expect(filter.code, isNull);
    expect(filter.active, isNull);
    expect(filter.createdAfter, isNull);
    expect(filter.createdBefore, isNull);
  });

  test('isEmpty is true for GiftCardFilter.empty', () {
    expect(GiftCardFilter.empty.isEmpty, isTrue);
  });

  test('isEmpty is true for a filter built with no arguments', () {
    expect(const GiftCardFilter().isEmpty, isTrue);
  });

  test('isEmpty is false when only the code is set', () {
    expect(const GiftCardFilter(code: 'abc').isEmpty, isFalse);
  });

  test('isEmpty is false when only active is false', () {
    expect(const GiftCardFilter(active: false).isEmpty, isFalse);
  });

  test('isEmpty is false when only active is true', () {
    expect(const GiftCardFilter(active: true).isEmpty, isFalse);
  });

  test('isEmpty is false when only createdAfter is set', () {
    expect(GiftCardFilter(createdAfter: DateTime(2026, 3, 1)).isEmpty, isFalse);
  });

  test('isEmpty is false when only createdBefore is set', () {
    expect(
      GiftCardFilter(createdBefore: DateTime(2026, 3, 31)).isEmpty,
      isFalse,
    );
  });

  test('two filters with the same values are equal', () {
    final a = GiftCardFilter(
      code: 'abc',
      active: true,
      createdAfter: DateTime(2026, 3, 1),
      createdBefore: DateTime(2026, 3, 31),
    );
    final b = GiftCardFilter(
      code: 'abc',
      active: true,
      createdAfter: DateTime(2026, 3, 1),
      createdBefore: DateTime(2026, 3, 31),
    );

    expect(a, b);
    expect(a.hashCode, b.hashCode);
  });

  test('two filters with different values are not equal', () {
    expect(
      const GiftCardFilter(active: true),
      isNot(const GiftCardFilter(active: false)),
    );
  });

  test('copyWith can reset active back to null', () {
    const filter = GiftCardFilter(active: true);

    final reset = filter.copyWith(active: null);

    expect(reset.active, isNull);
    expect(reset.isEmpty, isTrue);
  });

  test('copyWith keeps the other fields when changing one', () {
    final filter = GiftCardFilter(
      code: 'abc',
      createdAfter: DateTime(2026, 3, 1),
    );

    final updated = filter.copyWith(active: false);

    expect(updated.code, 'abc');
    expect(updated.createdAfter, DateTime(2026, 3, 1));
    expect(updated.active, isFalse);
  });
}
