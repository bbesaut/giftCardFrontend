import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gift_card_front/features/gift_cards/presentation/widgets/date_input_formatter.dart';

TextEditingValue _value(String text) {
  return TextEditingValue(
    text: text,
    selection: TextSelection.collapsed(offset: text.length),
  );
}

/// Applies [formatter] to a user edit going from [oldText] to [newText].
TextEditingValue _edit(String oldText, String newText) {
  return DateInputFormatter().formatEditUpdate(
    _value(oldText),
    _value(newText),
  );
}

/// Types [characters] one by one, like a user on a keyboard.
TextEditingValue _typeAll(String characters) {
  var current = TextEditingValue.empty;
  for (final character in characters.split('')) {
    current = DateInputFormatter().formatEditUpdate(
      current,
      _value('${current.text}$character'),
    );
  }
  return current;
}

void main() {
  group('DateInputFormatter', () {
    test('inserts the dots while typing digits one by one', () {
      expect(_typeAll('1').text, '1');
      expect(_typeAll('12').text, '12');
      expect(_typeAll('120').text, '12.0');
      expect(_typeAll('1203').text, '12.03');
      expect(_typeAll('12032').text, '12.03.2');
      expect(_typeAll('12032026').text, '12.03.2026');
    });

    test('ignores letters and symbols', () {
      expect(_edit('', 'a').text, '');
      expect(_edit('12', '12x').text, '12');
      expect(_edit('12.03', '12.03-').text, '12.03');
      expect(_edit('', 'ab1c2').text, '12');
    });

    test('caps the text at 10 characters', () {
      expect(_edit('12.03.2026', '12.03.20265').text, '12.03.2026');
      expect(_edit('', '1203202699').text, '12.03.2026');
    });

    test('deleting over a dot removes it without bringing it back', () {
      expect(_edit('12.', '12').text, '12');
      expect(_edit('12.', '1').text, '1');
      expect(_edit('12.03.', '12.03').text, '12.03');
    });

    test('pasting 8 digits formats them as dd.MM.yyyy', () {
      expect(_edit('', '12032026').text, '12.03.2026');
    });

    test('pasting an already formatted date keeps it unchanged', () {
      expect(_edit('', '12.03.2026').text, '12.03.2026');
    });

    test('keeps an empty text empty', () {
      expect(_edit('1', '').text, '');
      expect(_edit('', '').text, '');
    });

    test('keeps the caret at the end of the text', () {
      for (final typed in ['1', '120', '12032026']) {
        final result = _typeAll(typed);
        expect(
          result.selection,
          TextSelection.collapsed(offset: result.text.length),
        );
      }
      final pasted = _edit('', '12032026');
      expect(pasted.selection, const TextSelection.collapsed(offset: 10));
    });
  });
}
