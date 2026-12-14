import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gift_card_front/core/network/auth_interceptor.dart';
import 'package:gift_card_front/core/network/auth_session_store.dart';

void main() {
  late AuthSessionStore sessionStore;
  late AuthInterceptor interceptor;

  setUp(() {
    sessionStore = AuthSessionStore();
    interceptor = AuthInterceptor(sessionStore);
  });

  test('adds the Authorization header when a token is stored', () {
    sessionStore.save('jwt.token.value');
    final options = RequestOptions(path: '/api/v1/auth/me');

    interceptor.onRequest(options, RequestInterceptorHandler());

    expect(options.headers['Authorization'], 'Bearer jwt.token.value');
  });

  test('does not add an Authorization header when there is no token', () {
    final options = RequestOptions(path: '/api/v1/auth/me');

    interceptor.onRequest(options, RequestInterceptorHandler());

    expect(options.headers.containsKey('Authorization'), isFalse);
  });

  group('never attaches the header on login/refresh/logout', () {
    for (final path in [
      '/api/v1/auth/login',
      '/api/v1/auth/refresh',
      '/api/v1/auth/logout',
    ]) {
      test('$path, even with a token stored - the backend\'s '
          'JwtAuthenticationFilter would otherwise 401 on an expired one '
          'before its own public-route check ever runs', () {
        sessionStore.save('jwt.token.value');
        final options = RequestOptions(path: path);

        interceptor.onRequest(options, RequestInterceptorHandler());

        expect(options.headers.containsKey('Authorization'), isFalse);
      });
    }
  });
}
