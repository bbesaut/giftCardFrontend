import 'package:flutter/material.dart';

/// Total number of gift cards matching the current request, across all pages.
///
/// Unfiltered it reads "42 gift cards", filtered "3 gift cards found" - the
/// "found" wording tells the user the number is the outcome of their search.
class ResultsCount extends StatelessWidget {
  const ResultsCount({
    super.key,
    required this.totalElements,
    required this.filtered,
  });

  final int totalElements;
  final bool filtered;

  @override
  Widget build(BuildContext context) {
    final noun = totalElements == 1 ? 'gift card' : 'gift cards';
    final label = filtered
        ? '$totalElements $noun found'
        : '$totalElements $noun';
    return Text(label, style: Theme.of(context).textTheme.bodyMedium);
  }
}
