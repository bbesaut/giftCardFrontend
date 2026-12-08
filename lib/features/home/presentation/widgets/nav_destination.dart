import 'package:flutter/widgets.dart';

/// A single entry in HomePage's nav bar (Home, Gift Cards, and future
/// sections) - the single source of truth for both its wide-screen pill
/// button ([NavButton]) and its narrow-screen dropdown entry
/// ([NavMenuButton]).
class NavDestination {
  const NavDestination({
    required this.icon,
    required this.label,
    required this.onPressed,
  });

  final IconData icon;
  final String label;
  final VoidCallback onPressed;
}
