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
/// Each bound is exactly what its field shows: a valid date, or `null` when
/// the text is empty, incomplete or invalid. [onChanged] receives both bounds
/// and fires only when that pair differs from the last one sent (or from the
/// initial dates). A complete but invalid date shows an error; a From after
/// To shows an error on To and sends nothing. Each bound is optional.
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
  static const double stackBelowWidth = 300;

  static const String invalidDateMessage = 'Invalid date';
  static const String wrongOrderMessage = 'From must be on or before To';
  static const String _format = 'dd.mm.yyyy';

  @override
  State<GiftCardDateFilter> createState() => _GiftCardDateFilterState();
}

class _GiftCardDateFilterState extends State<GiftCardDateFilter> {
  /// Length of a complete `dd.mm.yyyy` text.
  static const int _completeLength = 10;

  late final TextEditingController _fromController = _controllerFor(
    widget.createdAfter,
  );
  late final TextEditingController _toController = _controllerFor(
    widget.createdBefore,
  );

  /// Last pair sent to [GiftCardDateFilter.onChanged], used only to skip
  /// edits that do not change what the filter receives.
  late ({DateTime? after, DateTime? before}) _emitted = (
    after: widget.createdAfter,
    before: widget.createdBefore,
  );

  String? _fromError;
  String? _toError;

  TextEditingController _controllerFor(DateTime? date) {
    return TextEditingController(text: date == null ? '' : formatDate(date));
  }

  void _onEdited(String _) {
    final fromText = _fromController.text;
    final toText = _toController.text;
    final from = parseDate(fromText);
    final to = parseDate(toText);
    final isWrongOrder = from != null && to != null && from.isAfter(to);

    setState(() {
      _fromError = _invalidDateError(fromText, from);
      _toError = isWrongOrder
          ? GiftCardDateFilter.wrongOrderMessage
          : _invalidDateError(toText, to);
    });

    final pair = (after: from, before: to);
    if (isWrongOrder || pair == _emitted) {
      return;
    }
    _emitted = pair;
    widget.onChanged(createdAfter: from, createdBefore: to);
  }

  /// "Invalid date" for a complete text that is not an accepted day, nothing
  /// for an incomplete one (the user is still typing).
  String? _invalidDateError(String text, DateTime? parsed) {
    final isCompleteButInvalid =
        text.length == _completeLength && parsed == null;
    return isCompleteButInvalid ? GiftCardDateFilter.invalidDateMessage : null;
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
      textInputAction: TextInputAction.next,
      onChanged: _onEdited,
    );
    final toField = _DateField(
      label: 'To',
      controller: _toController,
      errorText: _toError,
      textInputAction: TextInputAction.done,
      onChanged: _onEdited,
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
    required this.textInputAction,
    required this.onChanged,
  });

  final String label;
  final TextEditingController controller;
  final String? errorText;
  final TextInputAction textInputAction;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      onChanged: onChanged,
      keyboardType: TextInputType.number,
      textInputAction: textInputAction,
      inputFormatters: [DateInputFormatter()],
      decoration: InputDecoration(
        labelText: label,
        hintText: GiftCardDateFilter._format,
        errorText: errorText,
        border: const OutlineInputBorder(),
        isDense: true,
      ),
    );
  }
}
