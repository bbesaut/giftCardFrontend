import 'package:dio/dio.dart';

import 'auth_only_paths.dart';
import 'auth_session_store.dart';

/// Attaches the in-memory access token (if any) to every outgoing request
/// to a protected endpoint, such as `GET /me` or `GET /gift-cards`, so they
/// don't have to remember to read [AuthSessionStore] themselves.
///
/// Never attaches it to [authOnlyPaths] - see that constant's doc for why
/// login/refresh/logout must never get a (possibly expired) Bearer header.
class AuthInterceptor extends Interceptor {
  AuthInterceptor(this._sessionStore);

  final AuthSessionStore _sessionStore;

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    if (!authOnlyPaths.contains(options.path)) {
      final accessToken = _sessionStore.accessToken;
      if (accessToken != null) {
        options.headers['Authorization'] = 'Bearer $accessToken';
      }
    }
    handler.next(options);
  }
}
