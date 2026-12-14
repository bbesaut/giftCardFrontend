import 'package:flutter/material.dart';

import 'nav_destination.dart';

/// Narrow-screen nav bar entry: a single menu button collapsing every
/// [NavDestination] (Home, Gift Cards, and future sections) into a
/// dropdown, so the nav bar doesn't overflow on small widths.
///
/// Built on a raw [OverlayEntry] rather than [showMenu]/[PopupMenuButton]:
/// those bake in an 8px margin from the screen edges that can't be turned
/// off, which conflicts with pinning the dropdown flush to the left edge.
class NavMenuButton extends StatefulWidget {
  const NavMenuButton({super.key, required this.destinations});

  final List<NavDestination> destinations;

  @override
  State<NavMenuButton> createState() => _NavMenuButtonState();
}

class _NavMenuButtonState extends State<NavMenuButton> {
  // Stable across rebuilds so _openMenu can always find this button's own
  // RenderBox - a fresh GlobalKey per build would never resolve.
  final _buttonKey = GlobalKey();
  OverlayEntry? _menuEntry;

  void _openMenu(BuildContext context) {
    final appBarTheme = Theme.of(context).appBarTheme;
    final foreground = appBarTheme.foregroundColor;
    // A touch lighter than the app bar itself, same as the wide-screen nav
    // buttons, so the dropdown still reads as part of the same nav bar.
    final background = Color.alphaBlend(
      Colors.white.withValues(alpha: 0.15),
      appBarTheme.backgroundColor ?? Theme.of(context).colorScheme.primary,
    );

    final overlay = Overlay.of(context);
    final overlayBox = overlay.context.findRenderObject() as RenderBox;
    final buttonBox =
        _buttonKey.currentContext!.findRenderObject() as RenderBox;
    // The leading slot fills the app bar's full height, so this button's
    // own bottom edge *is* the app bar's bottom edge - measuring it directly
    // (rather than assuming a toolbar height) accounts for the status bar,
    // notches, etc. on a real device.
    final buttonBottom = buttonBox.localToGlobal(
      Offset(0, buttonBox.size.height),
      ancestor: overlayBox,
    );

    final entry = OverlayEntry(
      builder: (context) {
        return Stack(
          children: [
            // A transparent full-screen barrier: tapping outside the menu
            // closes it, like a standard dropdown.
            Positioned.fill(
              child: GestureDetector(
                behavior: HitTestBehavior.translucent,
                onTap: _closeMenu,
              ),
            ),
            Positioned(
              left: 0,
              top: buttonBottom.dy,
              child: Material(
                color: background,
                elevation: 8,
                child: IntrinsicWidth(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      for (final destination in widget.destinations)
                        ListTile(
                          leading: Icon(destination.icon, color: foreground),
                          title: Text(
                            destination.label,
                            style: TextStyle(color: foreground),
                          ),
                          onTap: () {
                            _closeMenu();
                            destination.onPressed();
                          },
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
    _menuEntry = entry;
    overlay.insert(entry);
  }

  void _closeMenu() {
    _menuEntry?.remove();
    _menuEntry = null;
  }

  @override
  void dispose() {
    _menuEntry?.remove();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final foreground = Theme.of(context).appBarTheme.foregroundColor;
    return IconButton(
      key: _buttonKey,
      icon: Icon(Icons.menu, color: foreground),
      onPressed: () => _openMenu(context),
    );
  }
}
