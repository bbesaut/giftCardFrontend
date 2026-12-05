import 'package:dio/dio.dart';

import 'refresh_token_store.dart';

/// Makes the backend's `refresh_token` cookie survive across requests and
/// app restarts on platforms where Dio's `io` adapter keeps no cookie jar at
/// all — every platform except web, see the "Cookie jar gotcha" note in
/// CLAUDE.md. Not needed on web: the browser already manages `HttpOnly`
/// cookies itself, and `Set-Cookie` is never readable from JS anyway.
///
/// Reads the cookie from the `Set-Cookie` response header after
/// login/refresh, persists it via [RefreshTokenStore], and re-attaches it as
/// a `Cookie` request header on calls under `/api/v1/auth`, the path the
/// backend scopes that cookie to.
class RefreshCookieInterceptor extends Interceptor {
  RefreshCookieInterceptor(this._store);

  static const _cookieName = 'refresh_token';
  static const _authPathPrefix = '/api/v1/auth';
  static const _setCookieHeader = 'set-cookie';

  final RefreshTokenStore _store;

  @override
  void onRequest(
    // every request that comes from the dio passes here
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    if (options.path.startsWith(_authPathPrefix)) {
      final refreshToken = await _store.read();
      if (refreshToken != null) {
        options.headers['Cookie'] = '$_cookieName=$refreshToken';
      }
    }
    handler.next(options);
  }

  @override
  void onResponse(
    // every response that arrives passes here
    Response<dynamic> response,
    ResponseInterceptorHandler handler,
  ) async {
    // Defensive: only trust a `Set-Cookie` that came back from our own
    // backend's auth endpoints. Dio's `Dio` instance is shared app-wide, so
    // without this check, any future call to a third-party API through the
    // same client (e.g. an absolute-URL request to a payment provider) that
    // happens to also set a cookie literally named `refresh_token` would
    // silently overwrite ours.
    if (response.requestOptions.path.startsWith(_authPathPrefix)) {
      final refreshToken = _extractCookieValue(
        // gives all 'set-cookie' headers to the function = set-cookie value or null
        response.headers[_setCookieHeader],
      );
      if (refreshToken != null) {
        await _store.save(
          refreshToken,
        ); // if we find one, we store it in the RefreshTokenStore
      }
    }
    handler.next(response);
  }

  static String? _extractCookieValue(List<String>? setCookieHeaders) {
    // checks all 'set-cookie' headers from the response, and returns the refreshToken value or null
    if (setCookieHeaders == null) {
      return null;
    }
    for (final header in setCookieHeaders) {
      final firstPair = header.split(';').first.trim();
      final separatorIndex = firstPair.indexOf('=');
      if (separatorIndex == -1) {
        continue;
      }
      final name = firstPair.substring(0, separatorIndex);
      if (name == _cookieName) {
        return firstPair.substring(separatorIndex + 1);
      }
    }
    return null;
  }
}
