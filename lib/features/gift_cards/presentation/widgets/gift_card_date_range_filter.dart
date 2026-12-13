import 'package:flutter/material.dart';

/// Button showing the selected creation date range (or a placeholder) and
/// opening the Material date range picker on tap.
///
/// Cancelling the picker is not a change: [onChanged] is only called with a
/// range the user actually confirmed. Clearing the range is done from the
/// page's "Clear" button.
class GiftCardDateRangeFilter extends StatelessWidget {
  const GiftCardDateRangeFilter({
    super.key,
    required this.createdAfter,
    required this.createdBefore,
    required this.onChanged,
  });

  static const String placeholder = 'Creation date';

  /// Oldest day the picker lets the user select.
  static final DateTime _firstDate = DateTime(2000);

  final DateTime? createdAfter;
  final DateTime? createdBefore;
  final ValueChanged<DateTimeRange?> onChanged;

  Future<void> _pickRange(BuildContext context) async {
    final start = createdAfter;
    final picked = await showDateRangePicker(
      context: context,
      firstDate: _firstDate,
      lastDate: DateTime.now(),
      initialDateRange: start == null
          ? null
          : DateTimeRange(start: start, end: createdBefore ?? start),
    );
    if (picked != null) onChanged(picked);
  }

  @override
  Widget build(BuildContext context) {
    final localizations = MaterialLocalizations.of(context);
    final label = [
      createdAfter,
      createdBefore,
    ].whereType<DateTime>().map(localizations.formatShortDate).join(' - ');
    return OutlinedButton.icon(
      onPressed: () => _pickRange(context),
      icon: const Icon(Icons.date_range),
      label: Text(label.isEmpty ? placeholder : label),
    );
  }
}
