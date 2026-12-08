import 'package:flutter/material.dart';

/// Nav bar entry for the "Gift Cards" section. Does not navigate itself -
/// HomePage owns which section is visible and swaps its own body, so its
/// app bar (this button, the user badge, logout) stays on screen the whole
/// time, like a classic website's top nav.
class GiftCardsNavButton extends StatelessWidget {
  const GiftCardsNavButton({super.key, required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final foreground = Theme.of(context).appBarTheme.foregroundColor;
    return TextButton.icon(
      style: TextButton.styleFrom(foregroundColor: foreground),
      icon: const Icon(Icons.card_giftcard),
      label: const Text('Gift Cards'),
      onPressed: onPressed,
    );
  }
}
