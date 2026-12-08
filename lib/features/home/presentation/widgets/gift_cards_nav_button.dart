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
      icon: const Icon(Icons.card_giftcard),
      label: const Text('GIFT CARDS'),
      onPressed: onPressed,
    );
  }
}
