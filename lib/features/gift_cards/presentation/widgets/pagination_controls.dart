import 'package:flutter/material.dart';

/// Previous/next arrows plus a sliding window of numbered page buttons
/// ("1, 2, 3...", 1-indexed for display), centered on the current page.
/// [currentPage] and the page numbers passed to [onPageSelected] are
/// 0-indexed, matching the backend's convention — only the on-screen labels
/// are 1-indexed.
class PaginationControls extends StatelessWidget {
  // widget to go to next or previous page
  const PaginationControls({
    super.key,
    required this.currentPage,
    required this.totalPages,
    required this.hasPrevious,
    required this.hasNext,
    required this.onPageSelected,
  });

  final int currentPage;
  final int totalPages;
  final bool hasPrevious;
  final bool hasNext;
  final ValueChanged<int> onPageSelected;

  /// How many page-number buttons are shown at once.
  static const int _windowSize = 5;

  @override
  Widget build(BuildContext context) {
    final windowSize = totalPages < _windowSize ? totalPages : _windowSize;
    final maxStart = totalPages - windowSize;
    final windowStart = (currentPage - windowSize ~/ 2).clamp(0, maxStart);
    final windowEnd = windowStart + windowSize;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          IconButton(
            icon: const Icon(Icons.chevron_left),
            tooltip: 'Previous page',
            onPressed: hasPrevious
                ? () => onPageSelected(currentPage - 1)
                : null,
          ),
          for (var page = windowStart; page < windowEnd; page++)
            _PageNumberButton(
              page: page,
              isSelected: page == currentPage,
              onPressed: () => onPageSelected(page),
            ),
          IconButton(
            icon: const Icon(Icons.chevron_right),
            tooltip: 'Next page',
            onPressed: hasNext ? () => onPageSelected(currentPage + 1) : null,
          ),
        ],
      ),
    );
  }
}

class _PageNumberButton extends StatelessWidget {
  const _PageNumberButton({
    required this.page,
    required this.isSelected,
    required this.onPressed,
  });

  final int page;
  final bool isSelected;
  final VoidCallback onPressed;

  /// Shared square-ish shape for both button states: fixed small size (no
  /// stretching to fit the label) and a slight corner radius instead of the
  /// default pill shape.
  static const _size = Size.square(40);
  static final _shape = RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(6),
    side: const BorderSide(color: Colors.grey, width: 1),
  );

  @override
  Widget build(BuildContext context) {
    final label = Text('${page + 1}');
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 2),
      child: isSelected
          ? FilledButton(
              onPressed: null,
              style: FilledButton.styleFrom(
                shape: _shape,
                fixedSize: _size,
                minimumSize: Size.zero,
                padding: EdgeInsets.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                visualDensity: VisualDensity.standard,
              ),
              child: label,
            )
          : TextButton(
              onPressed: onPressed,
              style: TextButton.styleFrom(
                foregroundColor: Theme.of(context).colorScheme.secondary,
                shape: _shape,
                fixedSize: _size,
                minimumSize: Size.zero,
                padding: EdgeInsets.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                visualDensity: VisualDensity.standard,
              ),
              child: label,
            ),
    );
  }
}
