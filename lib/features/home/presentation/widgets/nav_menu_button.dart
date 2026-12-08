import 'package:flutter/material.dart';

import 'nav_destination.dart';

/// Narrow-screen nav bar entry: a single menu button collapsing every
/// [NavDestination] (Home, Gift Cards, and future sections) into a
/// dropdown, so the nav bar doesn't overflow on small widths.
class NavMenuButton extends StatelessWidget {
  const NavMenuButton({super.key, required this.destinations});

  final List<NavDestination> destinations;

  @override
  Widget build(BuildContext context) {
    final foreground = Theme.of(context).appBarTheme.foregroundColor;
    return PopupMenuButton<NavDestination>(
      icon: Icon(Icons.menu, color: foreground),
      onSelected: (destination) => destination.onPressed(),
      itemBuilder: (context) => [
        for (final destination in destinations)
          PopupMenuItem<NavDestination>(
            value: destination,
            child: Row(
              children: [
                Icon(destination.icon),
                const SizedBox(width: 12),
                Text(destination.label),
              ],
            ),
          ),
      ],
    );
  }
}
