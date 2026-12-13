import 'package:flutter/material.dart';

import 'date_input_formatter.dart';
import 'date_text_parser.dart';

/// Creation date range as two typed `dd.mm.yyyy` fields (From / To).
///
/// Stateful because it owns the two [TextEditingController]s and the
/// validation messages. The initial dates are read once in [State.initState]:
/// to reset the fields, give the widget a new key (the page bumps a
/// [ValueKey] on "Clear", like for the search bar).
///
/// [onChanged] receives both current bounds and fires only when the edited
/// field becomes a complete valid date or becomes fully empty. Incomplete text
/// does nothing; a complete but invalid date, or a From after To, shows an
/// error and does nothing. Each bound is optional: one alone is allowed.
class GiftCardDateFilter extends StatefulWidget {
  const GiftCardDateFilter({
    super.key,
    required this.createdAfter,
    required this.createdBefore,
    required this.onChanged,
  });

  final DateTime? createdAfter;
  final DateTime? createdBefore;
  final void Function({DateTime? createdAfter, DateTime? createdBefore})
  onChanged;

  /// Under this width the two fields stack instead of sitting side by side.
  static const double stackBelowWidth = 420;

  static const String invalidDateMessage = 'Invalid date';
  static const String wrongOrderMessage = 'From must be on or before To';
  static const String _format = 'dd.mm.yyyy';

  @override
  State<GiftCardDateFilter> createState() => _GiftCardDateFilterState();
}

class _GiftCardDateFilterState extends State<GiftCardDateFilter> {
  late final TextEditingController _fromController = _controllerFor(
    widget.createdAfter,
  );
  late final TextEditingController _toController = _controllerFor(
    widget.createdBefore,
  );

  /// Last bounds sent to [GiftCardDateFilter.onChanged]. They stand in for a
  /// field whose text is incomplete, so typing in one field never wipes the
  /// bound of the other.
  late DateTime? _appliedAfter = widget.createdAfter;
  late DateTime? _appliedBefore = widget.createdBefore;

  String? _fromError;
  String? _toError;

  TextEditingController _controllerFor(DateTime? date) {
    return TextEditingController(text: date == null ? '' : formatDate(date));
  }

  void _onFromChanged(String text) => _onEdited(isFrom: true);

  void _onToChanged(String text) => _onEdited(isFrom: false);

  void _onEdited({required bool isFrom}) {
    final fromText = _fromController.text;
    final toText = _toController.text;
    final from = parseDate(fromText);
    final to = parseDate(toText);
    final orderError = _orderError(from, to);

    setState(() {
      _fromError = _invalidDateError(fromText, from);
      _toError = _invalidDateError(toText, to) ?? orderError;
    });

    final editedText = isFrom ? fromText : toText;
    final edited = isFrom ? from : to;
    final isIncompleteOrInvalid = editedText.isNotEmpty && edited == null;
    if (isIncompleteOrInvalid || orderError != null) {
      return;
    }

    // The other field keeps its own date; when its text is incomplete or
    // invalid, its last applied bound stands in so it is never wiped.
    final otherText = isFrom ? toText : fromText;
    final otherParsed = isFrom ? to : from;
    final otherApplied = isFrom ? _appliedBefore : _appliedAfter;
    final other = otherText.isEmpty ? null : (otherParsed ?? otherApplied);

    _appliedAfter = isFrom ? edited : other;
    _appliedBefore = isFrom ? other : edited;
    widget.onChanged(
      createdAfter: _appliedAfter,
      createdBefore: _appliedBefore,
    );
  }

  /// "Invalid date" for a complete text that is not a real day, nothing for
  /// an incomplete one (the user is still typing).
  String? _invalidDateError(String text, DateTime? parsed) {
    final isComplete = text.length == 10;
    return isComplete && parsed == null
        ? GiftCardDateFilter.invalidDateMessage
        : null;
  }

  String? _orderError(DateTime? from, DateTime? to) {
    final isWrongOrder = from != null && to != null && from.isAfter(to);
    return isWrongOrder ? GiftCardDateFilter.wrongOrderMessage : null;
  }

  @override
  void dispose() {
    _fromController.dispose();
    _toController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final fromField = _DateField(
      label: 'From',
      controller: _fromController,
      errorText: _fromError,
      onChanged: _onFromChanged,
    );
    final toField = _DateField(
      label: 'To',
      controller: _toController,
      errorText: _toError,
      onChanged: _onToChanged,
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < GiftCardDateFilter.stackBelowWidth) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [fromField, const SizedBox(height: 8), toField],
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: fromField),
            const SizedBox(width: 8),
            Expanded(child: toField),
          ],
        );
      },
    );
  }
}

class _DateField extends StatelessWidget {
  const _DateField({
    required this.label,
    required this.controller,
    required this.errorText,
    required this.onChanged,
  });

  final String label;
  final TextEditingController controller;
  final String? errorText;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      onChanged: onChanged,
      keyboardType: TextInputType.number,
      inputFormatters: [DateInputFormatter()],
      decoration: InputDecoration(
        labelText: label,
        helperText: GiftCardDateFilter._format,
        errorText: errorText,
        border: const OutlineInputBorder(),
        isDense: true,
      ),
    );
  }
}
