import 'package:flutter_test/flutter_test.dart';
import 'package:gift_card_front/core/config/app_config.dart';
import 'package:gift_card_front/core/config/environment.dart';

void main() {
  group('AppConfig', () {
    test('should_useDefaultApiBaseUrl_when_noDartDefineIsProvided', () {
      expect(AppConfig.apiBaseUrl, AppConfig.defaultApiBaseUrl);
    });

    test('should_haveNoTrailingSlash_when_usingDefaultApiBaseUrl', () {
      expect(AppConfig.defaultApiBaseUrl.endsWith('/'), isFalse);
    });

    test('should_useDevDefault_when_noEnvironmentDartDefineIsProvided', () {
      expect(AppConfig.environment, Environment.dev);
    });

    test('should_matchFromNameOfDefaultValue_when_usingDefault', () {
      expect(
        AppConfig.environment,
        Environment.fromName(AppConfig.defaultEnvironment),
      );
    });
  });
}
