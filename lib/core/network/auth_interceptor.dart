import 'package:dio/dio.dart';

import 'auth_session_store.dart';

/// Attaches the in-memory access token (if any) to every outgoing request,
/// so authenticated endpoints such as `GET /me` or `POST /logout` don't have
/// to remember to read [AuthSessionStore] themselves.
class AuthInterceptor extends Interceptor {
  AuthInterceptor(this._sessionStore);

  final AuthSessionStore _sessionStore;

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    final accessToken = _sessionStore.accessToken;
    if (accessToken != null) {
      options.headers['Authorization'] = 'Bearer $accessToken';
    }
    handler.next(options);
  }
}
