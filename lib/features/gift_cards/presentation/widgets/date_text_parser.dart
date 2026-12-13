final RegExp _dateShape = RegExp(r'^(\d{2})\.(\d{2})\.(\d{4})$');

/// Earliest year accepted: no gift card predates it, so an earlier year is
/// almost surely a typo. Future dates stay valid.
const int minimumYear = 2000;

/// Parses a strict `dd.MM.yyyy` text into a local calendar date.
///
/// Returns `null` for anything incomplete, non-padded, before [minimumYear]
/// or that is not a real calendar day (31.02, 29.02 of a non-leap year,
/// day 00, month 13...).
DateTime? parseDate(String text) {
  final match = _dateShape.firstMatch(text);
  if (match == null) {
    return null;
  }
  final day = int.parse(match.group(1)!);
  final month = int.parse(match.group(2)!);
  final year = int.parse(match.group(3)!);
  if (year < minimumYear) {
    return null;
  }

  final date = DateTime(year, month, day);
  // DateTime silently rolls an out-of-range day over to the next month
  // (DateTime(2025, 2, 29) is 2025-03-01), so check that the components
  // survived the round trip.
  final isRealDay = date.year == year && date.month == month && date.day == day;
  return isRealDay ? date : null;
}

/// Formats [date] as a zero-padded `dd.MM.yyyy`, the inverse of [parseDate].
String formatDate(DateTime date) {
  final day = date.day.toString().padLeft(2, '0');
  final month = date.month.toString().padLeft(2, '0');
  final year = date.year.toString().padLeft(4, '0');
  return '$day.$month.$year';
}
