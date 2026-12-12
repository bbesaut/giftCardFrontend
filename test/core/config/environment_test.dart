import 'package:flutter_test/flutter_test.dart';
import 'package:gift_card_front/core/config/environment.dart';

void main() {
  group('Environment.fromName', () {
    test('should_returnDev_when_valueIsDev', () {
      expect(Environment.fromName('dev'), Environment.dev);
    });

    test('should_returnStaging_when_valueIsStaging', () {
      expect(Environment.fromName('staging'), Environment.staging);
    });

    test('should_returnProd_when_valueIsProd', () {
      expect(Environment.fromName('prod'), Environment.prod);
    });

    test('should_returnDev_when_valueIsEmpty', () {
      expect(Environment.fromName(''), Environment.dev);
    });

    test('should_returnDev_when_valueIsUnknown', () {
      expect(Environment.fromName('qa'), Environment.dev);
    });

    test('should_returnDev_when_valueIsUnknownTypo', () {
      expect(Environment.fromName('porduction'), Environment.dev);
    });

    test('should_returnProd_when_valueIsUppercase', () {
      expect(Environment.fromName('PROD'), Environment.prod);
    });

    test('should_returnProd_when_valueHasWhitespace', () {
      expect(Environment.fromName(' prod '), Environment.prod);
    });

    test('should_returnMatchingEnvironment_when_valueIsEachEnumName', () {
      for (final environment in Environment.values) {
        expect(Environment.fromName(environment.name), environment);
      }
    });
  });
}
