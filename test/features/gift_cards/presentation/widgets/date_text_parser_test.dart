import 'package:flutter_test/flutter_test.dart';
import 'package:gift_card_front/features/gift_cards/presentation/widgets/date_text_parser.dart';

void main() {
  group('parseDate', () {
    test('returns the local calendar date of a valid dd.MM.yyyy', () {
      final result = parseDate('12.03.2026');

      expect(result, DateTime(2026, 3, 12));
      expect(result!.isUtc, isFalse);
    });

    test('accepts the leap day of a leap year', () {
      expect(parseDate('29.02.2024'), DateTime(2024, 2, 29));
    });

    test('rejects the leap day of a non-leap year', () {
      expect(parseDate('29.02.2025'), isNull);
    });

    test('rejects a day that does not exist in the month', () {
      expect(parseDate('31.02.2026'), isNull);
      expect(parseDate('31.04.2026'), isNull);
    });

    test('rejects day 00', () {
      expect(parseDate('00.01.2026'), isNull);
    });

    test('rejects month 13 and month 00', () {
      expect(parseDate('12.13.2026'), isNull);
      expect(parseDate('12.00.2026'), isNull);
    });

    test('rejects incomplete text', () {
      expect(parseDate('12'), isNull);
      expect(parseDate('12.0'), isNull);
      expect(parseDate('12.03.20'), isNull);
      expect(parseDate('12.03.202'), isNull);
    });

    test('rejects non-padded text', () {
      expect(parseDate('1.1.2026'), isNull);
    });

    test('rejects a year before 2000', () {
      expect(parseDate('31.12.1999'), isNull);
      expect(parseDate('01.01.0001'), isNull);
    });

    test('accepts 01.01.2000', () {
      expect(parseDate('01.01.2000'), DateTime(2000, 1, 1));
    });

    test('accepts a future date', () {
      expect(parseDate('31.12.2099'), DateTime(2099, 12, 31));
    });

    test('returns null for an empty text', () {
      expect(parseDate(''), isNull);
    });
  });

  group('formatDate', () {
    test('zero-pads day and month to dd.MM.yyyy', () {
      expect(formatDate(DateTime(2026, 3, 5)), '05.03.2026');
      expect(formatDate(DateTime(2027, 12, 31)), '31.12.2027');
    });

    test('is the inverse of parseDate', () {
      final date = DateTime(2024, 2, 29);

      expect(parseDate(formatDate(date)), date);
    });
  });
}
