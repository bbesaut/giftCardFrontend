import 'package:freezed_annotation/freezed_annotation.dart';

import '../../domain/entities/current_user.dart';

part 'session_state.freezed.dart';

/// Who is logged in, app-wide — unlike `LoginState`, which is scoped to the
/// login screen and discarded once it's left.
@freezed
sealed class SessionState with _$SessionState {
  const factory SessionState.initial() = SessionInitial;
  const factory SessionState.loading() = SessionLoading;
  const factory SessionState.authenticated(CurrentUser user) =
      SessionAuthenticated;
  const factory SessionState.unauthenticated() = SessionUnauthenticated;
}
