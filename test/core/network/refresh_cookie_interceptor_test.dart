import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gift_card_front/core/network/refresh_cookie_interceptor.dart';
import 'package:gift_card_front/core/network/refresh_token_store.dart';
import 'package:mocktail/mocktail.dart';

class _MockRefreshTokenStore extends Mock implements RefreshTokenStore {}

// RefreshCookieInterceptor overrides onRequest/onResponse with `async`
// bodies, but Interceptor declares them `void` (see interceptor.dart's own
// docs on this). Calling through a `dynamic`-typed tear-off, like Dio does
// internally, recovers the real Future so the test can await it instead of
// racing the interceptor's async work.
Future<void> _runOnRequest(
  RefreshCookieInterceptor interceptor,
  RequestOptions options,
  RequestInterceptorHandler handler,
) async {
  final dynamic onRequest = interceptor.onRequest;
  await onRequest(options, handler);
}

Future<void> _runOnResponse(
  RefreshCookieInterceptor interceptor,
  Response<dynamic> response,
  ResponseInterceptorHandler handler,
) async {
  final dynamic onResponse = interceptor.onResponse;
  await onResponse(response, handler);
}

void main() {
  late _MockRefreshTokenStore store;
  late RefreshCookieInterceptor interceptor;

  setUp(() {
    store = _MockRefreshTokenStore();
    interceptor = RefreshCookieInterceptor(store);
  });

  group('onRequest', () {
    test(
      'attaches the Cookie header on an auth path when a token is stored',
      () async {
        when(() => store.read()).thenAnswer((_) async => 'cookie-value');
        final options = RequestOptions(path: '/api/v1/auth/refresh');

        await _runOnRequest(interceptor, options, RequestInterceptorHandler());

        expect(options.headers['Cookie'], 'refresh_token=cookie-value');
      },
    );

    test('does not read the store on a non-auth path', () async {
      final options = RequestOptions(path: '/api/v1/gift-cards');

      await _runOnRequest(interceptor, options, RequestInterceptorHandler());

      expect(options.headers.containsKey('Cookie'), isFalse);
      verifyNever(() => store.read());
    });

    test('does not attach a Cookie header when nothing is stored', () async {
      when(() => store.read()).thenAnswer((_) async => null);
      final options = RequestOptions(path: '/api/v1/auth/refresh');

      await _runOnRequest(interceptor, options, RequestInterceptorHandler());

      expect(options.headers.containsKey('Cookie'), isFalse);
    });
  });

  group('onResponse', () {
    test(
      'saves the refresh_token value from Set-Cookie on an auth response',
      () async {
        when(() => store.save(any())).thenAnswer((_) async {});
        final requestOptions = RequestOptions(path: '/api/v1/auth/login');
        final response = Response<dynamic>(
          requestOptions: requestOptions,
          headers: Headers.fromMap({
            'set-cookie': [
              'refresh_token=cookie-value; Path=/api/v1/auth; HttpOnly',
            ],
          }),
        );

        await _runOnResponse(
          interceptor,
          response,
          ResponseInterceptorHandler(),
        );

        verify(() => store.save('cookie-value')).called(1);
      },
    );

    test('finds refresh_token among several Set-Cookie entries', () async {
      when(() => store.save(any())).thenAnswer((_) async {});
      final requestOptions = RequestOptions(path: '/api/v1/auth/login');
      final response = Response<dynamic>(
        requestOptions: requestOptions,
        headers: Headers.fromMap({
          'set-cookie': [
            'other_cookie=irrelevant',
            'refresh_token=cookie-value; Path=/api/v1/auth; HttpOnly',
          ],
        }),
      );

      await _runOnResponse(interceptor, response, ResponseInterceptorHandler());

      verify(() => store.save('cookie-value')).called(1);
    });

    test('ignores a Set-Cookie that does not come from an auth path', () async {
      final requestOptions = RequestOptions(path: '/api/v1/gift-cards');
      final response = Response<dynamic>(
        requestOptions: requestOptions,
        headers: Headers.fromMap({
          'set-cookie': ['refresh_token=cookie-value'],
        }),
      );

      await _runOnResponse(interceptor, response, ResponseInterceptorHandler());

      verifyNever(() => store.save(any()));
    });

    test('does nothing when there is no Set-Cookie header', () async {
      final requestOptions = RequestOptions(path: '/api/v1/auth/login');
      final response = Response<dynamic>(
        requestOptions: requestOptions,
        headers: Headers(),
      );

      await _runOnResponse(interceptor, response, ResponseInterceptorHandler());

      verifyNever(() => store.save(any()));
    });

    test(
      'does nothing when Set-Cookie does not contain refresh_token',
      () async {
        final requestOptions = RequestOptions(path: '/api/v1/auth/login');
        final response = Response<dynamic>(
          requestOptions: requestOptions,
          headers: Headers.fromMap({
            'set-cookie': ['other_cookie=irrelevant'],
          }),
        );

        await _runOnResponse(
          interceptor,
          response,
          ResponseInterceptorHandler(),
        );

        verifyNever(() => store.save(any()));
      },
    );
  });
}
