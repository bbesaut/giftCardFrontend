import 'package:flutter/material.dart';

/// Centralizes the app's visual identity so screens read
/// `Theme.of(context)` instead of hardcoding colors.
abstract final class AppTheme {
  /// Square-ish corners (4 px, same as an [OutlineInputBorder]) for the list
  /// filter controls (status switch, Clear button), so they match the text
  /// fields next to them. Applied explicitly to those controls only, not
  /// through the global theme.
  static const RoundedRectangleBorder filterControlShape =
      RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(4)),
      );

  static ThemeData get light {
    final colorScheme = ColorScheme.fromSeed(seedColor: Colors.deepOrange);
    return ThemeData(
      colorScheme: colorScheme,
      useMaterial3: true,
      appBarTheme: AppBarTheme(
        backgroundColor: colorScheme.primary,
        foregroundColor: colorScheme.onPrimary,
      ),
    );
  }
}
