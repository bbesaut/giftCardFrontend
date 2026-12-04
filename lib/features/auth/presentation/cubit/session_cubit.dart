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

  /// Revokes the session server-side and clears it locally regardless of
  /// the server call's outcome — see `AuthRepository.logout`.
  Future<void> logout() async {
    await _authRepository.logout();
    emit(const SessionState.unauthenticated());
  }
}
