import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gift_card_front/core/network/auth_session_store.dart';
import 'package:gift_card_front/core/network/refresh_token_store.dart';
import 'package:gift_card_front/core/network/token_refresh_interceptor.dart';
import 'package:mocktail/mocktail.dart';

class _MockAuthSessionStore extends Mock implements AuthSessionStore {}

class _MockRefreshTokenStore extends Mock implements RefreshTokenStore {}

class _MockDio extends Mock implements Dio {}

/// Records what the interceptor did instead of completing the real
/// handler's completer — `ErrorInterceptorHandler.future` is `@protected`
/// (reserved for `Interceptor` subclasses, which a test isn't), so this is
/// the handler itself overridden to observe the outcome instead.
class _RecordingErrorHandler extends ErrorInterceptorHandler {
  Response<dynamic>? resolvedWith;
  DioException? forwardedError;

  @override
  void resolve(Response<dynamic> response) {
    resolvedWith = response;
  }

  @override
  void next(DioException error) {
    forwardedError = error;
  }
}

// TokenRefreshInterceptor overrides onError with an `async` body, but
// Interceptor declares it `void` (see the class's own doc on why). Calling
// through a `dynamic` tear-off, same trick as refresh_cookie_interceptor_test,
// recovers the real Future so the test can await it instead of racing it.
Future<void> _runOnError(
  TokenRefreshInterceptor interceptor,
  DioException error,
  _RecordingErrorHandler handler,
) async {
  final dynamic onError = interceptor.onError;
  await onError(error, handler);
}

DioException _unauthorizedError(String path, {Map<String, dynamic>? extra}) {
  final requestOptions = RequestOptions(path: path, extra: extra ?? {});
  return DioException(
    requestOptions: requestOptions,
    response: Response<dynamic>(
      requestOptions: requestOptions,
      statusCode: 401,
    ),
  );
}

void main() {
  setUpAll(() {
    registerFallbackValue(RequestOptions(path: '/api/v1/gift-cards'));
  });

  late _MockAuthSessionStore sessionStore;
  late _MockRefreshTokenStore refreshTokenStore;
  late _MockDio dio;
  late bool sessionExpired;
  late TokenRefreshInterceptor interceptor;

  setUp(() {
    sessionStore = _MockAuthSessionStore();
    refreshTokenStore = _MockRefreshTokenStore();
    dio = _MockDio();
    sessionExpired = false;
    interceptor = TokenRefreshInterceptor(
      sessionStore,
      refreshTokenStore,
      () => dio,
      () => sessionExpired = true,
    );
  });

  group('eligibility', () {
    test('forwards a non-401 error without attempting a refresh', () async {
      final requestOptions = RequestOptions(path: '/api/v1/gift-cards');
      final error = DioException(
        requestOptions: requestOptions,
        response: Response<dynamic>(
          requestOptions: requestOptions,
          statusCode: 500,
        ),
      );
      final handler = _RecordingErrorHandler();

      await _runOnError(interceptor, error, handler);

      verifyNever(() => dio.post<Map<String, dynamic>>(any()));
      expect(handler.forwardedError, same(error));
    });

    test(
      'forwards a 401 on /api/v1/auth/login without attempting a refresh',
      () async {
        final error = _unauthorizedError('/api/v1/auth/login');
        final handler = _RecordingErrorHandler();

        await _runOnError(interceptor, error, handler);

        verifyNever(() => dio.post<Map<String, dynamic>>(any()));
        expect(handler.forwardedError, same(error));
      },
    );

    test(
      'forwards a 401 on /api/v1/auth/refresh without attempting a refresh',
      () async {
        final error = _unauthorizedError('/api/v1/auth/refresh');
        final handler = _RecordingErrorHandler();

        await _runOnError(interceptor, error, handler);

        verifyNever(() => dio.post<Map<String, dynamic>>(any()));
        expect(handler.forwardedError, same(error));
      },
    );

    test(
      'forwards a 401 on /api/v1/auth/logout without attempting a refresh',
      () async {
        final error = _unauthorizedError('/api/v1/auth/logout');
        final handler = _RecordingErrorHandler();

        await _runOnError(interceptor, error, handler);

        verifyNever(() => dio.post<Map<String, dynamic>>(any()));
        expect(handler.forwardedError, same(error));
      },
    );

    test('attempts a refresh for a 401 on /api/v1/auth/me (not just non-auth paths)', () async {
      when(() => dio.post<Map<String, dynamic>>('/api/v1/auth/refresh'))
          .thenAnswer(
            (_) async => Response(
              requestOptions: RequestOptions(path: '/api/v1/auth/refresh'),
              data: {'accessToken': 'new.jwt.token'},
            ),
          );
      when(() => dio.fetch<dynamic>(any())).thenAnswer(
        (_) async => Response(
          requestOptions: RequestOptions(path: '/api/v1/auth/me'),
          statusCode: 200,
        ),
      );
      final error = _unauthorizedError('/api/v1/auth/me');
      final handler = _RecordingErrorHandler();

      await _runOnError(interceptor, error, handler);

      verify(() => dio.post<Map<String, dynamic>>('/api/v1/auth/refresh'))
          .called(1);
    });

    test(
      'forwards the error without retrying when it was already retried once',
      () async {
        final error = _unauthorizedError(
          '/api/v1/gift-cards',
          extra: {'tokenRefreshRetried': true},
        );
        final handler = _RecordingErrorHandler();

        await _runOnError(interceptor, error, handler);

        verifyNever(() => dio.post<Map<String, dynamic>>(any()));
        expect(handler.forwardedError, same(error));
      },
    );
  });

  group('refresh succeeds', () {
    setUp(() {
      when(() => dio.post<Map<String, dynamic>>('/api/v1/auth/refresh'))
          .thenAnswer(
            (_) async => Response(
              requestOptions: RequestOptions(path: '/api/v1/auth/refresh'),
              data: {'accessToken': 'new.jwt.token'},
            ),
          );
    });

    test('saves the new access token', () async {
      when(() => dio.fetch<dynamic>(any())).thenAnswer(
        (_) async => Response(
          requestOptions: RequestOptions(path: '/api/v1/gift-cards'),
          statusCode: 200,
        ),
      );
      final error = _unauthorizedError('/api/v1/gift-cards');
      final handler = _RecordingErrorHandler();

      await _runOnError(interceptor, error, handler);

      verify(() => sessionStore.save('new.jwt.token')).called(1);
    });

    test('resolves the handler with the retried request\'s response', () async {
      final retriedResponse = Response<dynamic>(
        requestOptions: RequestOptions(path: '/api/v1/gift-cards'),
        statusCode: 200,
        data: {'content': []},
      );
      when(() => dio.fetch<dynamic>(any()))
          .thenAnswer((_) async => retriedResponse);
      final error = _unauthorizedError('/api/v1/gift-cards');
      final handler = _RecordingErrorHandler();

      await _runOnError(interceptor, error, handler);

      expect(handler.resolvedWith, same(retriedResponse));
      expect(handler.forwardedError, isNull);
    });

    test(
      'marks the retried request so a second 401 on it is not retried again',
      () async {
        when(() => dio.fetch<dynamic>(any())).thenAnswer(
          (_) async => Response(
            requestOptions: RequestOptions(path: '/api/v1/gift-cards'),
            statusCode: 200,
          ),
        );
        final error = _unauthorizedError('/api/v1/gift-cards');
        final handler = _RecordingErrorHandler();

        await _runOnError(interceptor, error, handler);

        expect(error.requestOptions.extra['tokenRefreshRetried'], isTrue);
      },
    );

    test('concurrent 401s share a single refresh call', () async {
      when(() => dio.fetch<dynamic>(any())).thenAnswer(
        (_) async => Response(
          requestOptions: RequestOptions(path: '/api/v1/gift-cards'),
          statusCode: 200,
        ),
      );
      final firstError = _unauthorizedError('/api/v1/gift-cards');
      final secondError = _unauthorizedError('/api/v1/other-endpoint');

      await Future.wait([
        _runOnError(interceptor, firstError, _RecordingErrorHandler()),
        _runOnError(interceptor, secondError, _RecordingErrorHandler()),
      ]);

      verify(() => dio.post<Map<String, dynamic>>('/api/v1/auth/refresh'))
          .called(1);
    });
  });

  group('refresh fails', () {
    setUp(() {
      when(() => dio.post<Map<String, dynamic>>('/api/v1/auth/refresh'))
          .thenThrow(
            DioException(
              requestOptions: RequestOptions(path: '/api/v1/auth/refresh'),
              response: Response<dynamic>(
                requestOptions: RequestOptions(path: '/api/v1/auth/refresh'),
                statusCode: 401,
              ),
            ),
          );
      when(() => refreshTokenStore.clear()).thenAnswer((_) async {});
    });

    test('clears both token stores and signals session expiry when the '
        'refresh call itself returns 401', () async {
      final error = _unauthorizedError('/api/v1/gift-cards');
      final handler = _RecordingErrorHandler();

      await _runOnError(interceptor, error, handler);

      verify(() => sessionStore.clear()).called(1);
      verify(() => refreshTokenStore.clear()).called(1);
      expect(sessionExpired, isTrue);
    });

    test(
      'forwards the original 401 (does not retry) when the refresh fails',
      () async {
        final error = _unauthorizedError('/api/v1/gift-cards');
        final handler = _RecordingErrorHandler();

        await _runOnError(interceptor, error, handler);

        expect(handler.forwardedError, same(error));
        verifyNever(() => dio.fetch<dynamic>(any()));
      },
    );
  });
}
