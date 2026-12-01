import 'package:flutter_test/flutter_test.dart';
import 'package:gift_card_front/core/network/auth_session_store.dart';

void main() {
  late AuthSessionStore store;

  setUp(() => store = AuthSessionStore());

  test('starts with no access token', () {
    expect(store.accessToken, isNull);
    expect(store.isAuthenticated, isFalse);
  });

  test('save keeps the access token in memory', () {
    store.save('jwt.token.value');

    expect(store.accessToken, 'jwt.token.value');
    expect(store.isAuthenticated, isTrue);
  });

  test('clear removes the access token', () {
    store.save('jwt.token.value');

    store.clear();

    expect(store.accessToken, isNull);
    expect(store.isAuthenticated, isFalse);
  });
}
