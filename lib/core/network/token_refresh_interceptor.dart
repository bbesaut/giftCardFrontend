import 'dart:async';

import 'package:dio/dio.dart';

import 'auth_only_paths.dart';
import 'auth_session_store.dart';
import 'refresh_token_store.dart';

/// Called once a refresh attempt has definitively failed (the refresh token
/// itself is invalid/expired/revoked) so the app layer can react — e.g. drop
/// `SessionCubit` to `unauthenticated` and show the login screen again.
typedef SessionExpiredCallback = void Function();

/// Implements the backend contract's "map 401 -> refresh once then logout"
/// rule (see CLAUDE.md), as a single shared choke point every request
/// already goes through — the same reasoning as [AuthInterceptor] and
/// [RefreshCookieInterceptor]. Without this, every repository has to handle
/// its own 401 by hand the moment the ~15 min access token lapses, even
/// after a short idle period.
///
/// Must be registered last in `service_locator.dart`'s interceptor list.
/// Dio runs `onRequest`, `onResponse` *and* `onError` in the same FIFO
/// order interceptors were added (unlike most HTTP clients, it does not
/// reverse the order for the response/error phases) — [AuthInterceptor]
/// and [RefreshCookieInterceptor] don't override `onError` at all, so this
/// still ends up being the one that actually sees the 401 either way, but
/// registering it last keeps that assumption from becoming false the day
/// another interceptor adds its own `onError`.
///
/// Takes a `Dio Function()` rather than a `Dio` because this interceptor is
/// itself registered on the Dio instance it needs to call back into: the
/// provider defers resolution until a refresh is actually attempted, after
/// that Dio singleton has finished being built.
class TokenRefreshInterceptor extends Interceptor {
  TokenRefreshInterceptor(
    this._sessionStore,
    this._refreshTokenStore,
    this._dio,
    this._onSessionExpired,
  );

  static const _refreshPath = '/api/v1/auth/refresh';

  /// Marks a request that already went through one refresh-and-retry cycle,
  /// so a second 401 on the retried request is never retried again.
  static const _retriedFlag = 'tokenRefreshRetried';

  final AuthSessionStore _sessionStore;
  final RefreshTokenStore _refreshTokenStore;
  final Dio Function() _dio;
  final SessionExpiredCallback _onSessionExpired;

  /// Non-null while a refresh is in flight, so concurrent 401s (several
  /// requests expiring at once) share one `POST /refresh` call instead of
  /// each firing their own.
  Completer<bool>? _refreshCompleter;

  // Declared `void` to match `Interceptor.onError`'s signature, but the
  // `async` body returns a real `Future<void>` at runtime. Dio dispatches
  // through a dynamic tear-off precisely to recover that Future (see
  // `Interceptor`'s own docs on this) instead of firing the refresh and
  // moving on before it settles.
  @override
  void onError(DioException err, ErrorInterceptorHandler handler) async {
    // when HTTP code is >= 400
    final request = err.requestOptions;
    final eligible = // eligible if the failed request path exists (is not in the excluded paths) and the request has not been retired already
        err.response?.statusCode == 401 && // unauthorized
        !authOnlyPaths.contains(request.path) &&
        request.extra[_retriedFlag] != true;

    if (!eligible) {
      // if not eligible, return
      handler.next(err);
      return;
    }

    final refreshed = await _refreshAccessToken();
    if (!refreshed) {
      handler.next(err);
      return;
    }

    try {
      // if refresh successful
      request.extra[_retriedFlag] = true;
      final response = await _dio().fetch<dynamic>(
        request,
      ); // re send the request
      handler.resolve(response);
    } on DioException catch (retryError) {
      handler.next(retryError);
    }
  }

  Future<bool> _refreshAccessToken() {
    // uses Single Flight Mecanism (if many request get a 401 at the same time, they all wait the same refresh instead of all starting their own refresh request)
    final inFlight = _refreshCompleter;
    if (inFlight != null) {
      // if exists = a refresh is already running
      return inFlight.future; // we don't start another one
    }

    final completer =
        Completer<
          bool
        >(); // can communicate the refresh result to all other waiting requests
    _refreshCompleter = completer;
    unawaited(
      // we don't wait for the result
      _performRefresh().then(completer.complete).whenComplete(() {
        // when refreshed, gives the bool to all waiting requests
        _refreshCompleter = null;
      }),
    );
    return completer.future;
  }

  Future<bool> _performRefresh() async {
    try {
      final response = await _dio().post<Map<String, dynamic>>(_refreshPath);
      final accessToken = response.data?['accessToken'] as String?;
      if (accessToken == null) {
        await _expireSession();
        return false;
      }
      _sessionStore.save(accessToken);
      return true;
    } on DioException {
      await _expireSession();
      return false;
    }
  }

  Future<void> _expireSession() async {
    _sessionStore.clear();
    await _refreshTokenStore.clear();
    _onSessionExpired();
  }
}
