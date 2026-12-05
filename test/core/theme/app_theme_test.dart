import 'package:flutter_test/flutter_test.dart';
import 'package:gift_card_front/core/theme/app_theme.dart';

void main() {
  group('AppTheme', () {
    test('should_enableMaterial3_when_buildingTheLightTheme', () {
      expect(AppTheme.light.useMaterial3, isTrue);
    });

    test('should_styleAppBarFromColorScheme_when_buildingTheLightTheme', () {
      final theme = AppTheme.light;

      expect(theme.appBarTheme.backgroundColor, theme.colorScheme.primary);
      expect(theme.appBarTheme.foregroundColor, theme.colorScheme.onPrimary);
    });
  });
}
