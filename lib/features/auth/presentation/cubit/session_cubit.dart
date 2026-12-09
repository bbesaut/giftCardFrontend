import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/repositories/auth_repository.dart';
import 'session_state.dart';

/// Holds "who is logged in" for the whole app. Long-lived (registered as a
/// singleton), unlike `LoginCubit`, which is scoped to the login screen.
class SessionCubit extends Cubit<SessionState> {
  SessionCubit(this._authRepository) : super(const SessionState.initial());

  final AuthRepository _authRepository;

  /// Fetches the current user's profile (`GET /me`). Called right after a
  /// successful login to bootstrap the session.
  Future<void> loadCurrentUser() async {
    emit(const SessionState.loading());
    final result = await _authRepository.getCurrentUser();
    result.match(
      (failure) => emit(const SessionState.unauthenticated()),
      (user) => emit(SessionState.authenticated(user)),
    );
  }

  /// Silently restores a session on app boot (startup, or a web page
  /// reload), using the `refresh_token` cookie instead of asking the user to
  /// log in again. A `Left` here just means "no valid cookie" (first visit,
  /// expired/revoked token) — not an error to surface, so `/me` is skipped
  /// and the session stays unauthenticated.
  Future<void> restoreSession() async {
    emit(const SessionState.loading());
    final refreshResult = await _authRepository.refreshSession();
    final restored = refreshResult.match((_) => false, (_) => true);
    if (!restored) {
      emit(const SessionState.unauthenticated());
      return;
    }
    await loadCurrentUser();
  }

  /// Revokes the session server-side and clears it locally regardless of
  /// the server call's outcome — see `AuthRepository.logout`.
  Future<void> logout() async {
    await _authRepository.logout();
    emit(const SessionState.unauthenticated());
  }

  /// Drops to `unauthenticated` without calling the backend, unlike
  /// [logout]. Called when `TokenRefreshInterceptor` gives up on a 401
  /// because the refresh token itself turned out to be invalid/expired/
  /// revoked — the session is already dead server-side, so there's nothing
  /// left to revoke, just the local state to clear.
  void expireSession() {
    emit(const SessionState.unauthenticated());
  }
}
