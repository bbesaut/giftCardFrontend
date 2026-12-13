import 'package:flutter/material.dart';

/// Free-text search on the gift card code.
///
/// Stateful only because it owns a [TextEditingController]. [code] is the
/// value the cubit has applied: it is pushed into the field only when it
/// changes (e.g. after "Clear") and differs from what is typed, so a parent
/// rebuild with a stale code, while the debounce is pending, never wipes the
/// user's input.
class GiftCardsSearchBar extends StatefulWidget {
  const GiftCardsSearchBar({
    super.key,
    required this.code,
    required this.onChanged,
  });

  final String code;
  final ValueChanged<String> onChanged;

  @override
  State<GiftCardsSearchBar> createState() => _GiftCardsSearchBarState();
}

class _GiftCardsSearchBarState extends State<GiftCardsSearchBar> {
  late final TextEditingController _controller = TextEditingController(
    text: widget.code,
  );

  @override
  void didUpdateWidget(GiftCardsSearchBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    // The cubit stores the trimmed code: compare trimmed, so applying "abc"
    // does not erase the trailing space the user is typing ("abc ").
    if (widget.code != oldWidget.code &&
        _controller.text.trim() != widget.code) {
      _controller.value = TextEditingValue(
        text: widget.code,
        selection: TextSelection.collapsed(offset: widget.code.length),
      );
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: _controller,
      onChanged: widget.onChanged,
      decoration: const InputDecoration(
        // Label only, no hintText: a hint vanishes once the user types, the
        // label floats and stays visible (accessibility). Using both would
        // also render the same text twice.
        labelText: 'Search by code',
        prefixIcon: Icon(Icons.search),
        border: OutlineInputBorder(),
        isDense: true,
      ),
    );
  }
}
