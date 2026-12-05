import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gift_card_front/core/network/refresh_token_store.dart';
import 'package:mocktail/mocktail.dart';

class _MockFlutterSecureStorage extends Mock implements FlutterSecureStorage {}

void main() {
  late _MockFlutterSecureStorage secureStorage;
  late RefreshTokenStore store;

  setUp(() {
    secureStorage = _MockFlutterSecureStorage();
    store = RefreshTokenStore(secureStorage);
  });

  test('read returns the value stored under the "refresh_token" key', () async {
    when(
      () => secureStorage.read(key: 'refresh_token'),
    ).thenAnswer((_) async => 'cookie-value');

    final result = await store.read();

    expect(result, 'cookie-value');
  });

  test('read returns null when nothing is stored', () async {
    when(
      () => secureStorage.read(key: 'refresh_token'),
    ).thenAnswer((_) async => null);

    final result = await store.read();

    expect(result, isNull);
  });

  test('save writes the value under the "refresh_token" key', () async {
    when(
      () => secureStorage.write(key: 'refresh_token', value: 'cookie-value'),
    ).thenAnswer((_) async {});

    await store.save('cookie-value');

    verify(
      () => secureStorage.write(key: 'refresh_token', value: 'cookie-value'),
    ).called(1);
  });

  test('clear deletes the "refresh_token" key', () async {
    when(
      () => secureStorage.delete(key: 'refresh_token'),
    ).thenAnswer((_) async {});

    await store.clear();

    verify(() => secureStorage.delete(key: 'refresh_token')).called(1);
  });
}
