import 'package:flutter/material.dart';

import 'nav_destination.dart';

/// Wide-screen nav bar entry: an uppercase, lightly-tinted pill button.
/// Does not navigate itself - [NavDestination.onPressed] owns that, so
/// HomePage's app bar (these buttons, the user badge, logout) stays on
/// screen the whole time, like a classic website's top nav.
class NavButton extends StatelessWidget {
  const NavButton({super.key, required this.destination});

  final NavDestination destination;

  @override
  Widget build(BuildContext context) {
    final appBarTheme = Theme.of(context).appBarTheme;
    final foreground = appBarTheme.foregroundColor;
    // A touch lighter than the app bar itself, so the button reads as a
    // button rather than blending into the bar.
    final background = Color.alphaBlend(
      Colors.white.withValues(alpha: 0.15),
      appBarTheme.backgroundColor ?? Theme.of(context).colorScheme.primary,
    );
    return TextButton.icon(
      style: TextButton.styleFrom(
        foregroundColor: foreground,
        backgroundColor: background,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
      icon: Icon(destination.icon),
      label: Text(destination.label),
      onPressed: destination.onPressed,
    );
  }
}
