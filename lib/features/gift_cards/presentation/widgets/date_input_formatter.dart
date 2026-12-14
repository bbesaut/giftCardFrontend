import 'package:flutter/services.dart';

/// Masks the typed text as `dd.MM.yyyy`.
///
/// Keeps the digits only (at most 8) and rebuilds the text from them, so every
/// edit goes through one path: typing, pasting `12032026` or `12.03.2026`, and
/// deleting. A dot is only inserted in front of a following digit, which is
/// why deleting over a dot works (`12.` -> `12` stays `12`). The caret always
/// goes to the end: dates are typed left to right.
class DateInputFormatter extends TextInputFormatter {
  static const int _maxDigits = 8;

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final digits = newValue.text.replaceAll(RegExp(r'\D'), '');
    final capped = digits.length > _maxDigits
        ? digits.substring(0, _maxDigits)
        : digits;

    final text = _withDots(capped);
    return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }

  String _withDots(String digits) {
    final buffer = StringBuffer();
    for (var index = 0; index < digits.length; index++) {
      if (index == 2 || index == 4) {
        buffer.write('.');
      }
      buffer.write(digits[index]);
    }
    return buffer.toString();
  }
}
