import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';

/// All / Active / Inactive switch. `null` means "no status constraint", the
/// same convention as `GiftCardFilter.active`.
class GiftCardStatusFilter extends StatelessWidget {
  const GiftCardStatusFilter({
    super.key,
    required this.active,
    required this.onChanged,
  });

  final bool? active;
  final ValueChanged<bool?> onChanged;

  @override
  Widget build(BuildContext context) {
    return SegmentedButton<bool?>(
      showSelectedIcon: false,
      style: SegmentedButton.styleFrom(shape: AppTheme.filterControlShape),
      segments: const [
        ButtonSegment<bool?>(value: null, label: Text('All')),
        ButtonSegment<bool?>(value: true, label: Text('Active')),
        ButtonSegment<bool?>(value: false, label: Text('Inactive')),
      ],
      selected: {active},
      onSelectionChanged: (selection) => onChanged(selection.first),
    );
  }
}
