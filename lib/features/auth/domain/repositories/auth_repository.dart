import 'package:fpdart/fpdart.dart';

import '../../../../core/error/failure.dart';
import '../entities/auth_session.dart';
import '../entities/current_user.dart';

/// Port the data layer implements and the presentation layer depends on.
abstract interface class AuthRepository {
  // abstract = not instanciable directly, interface = other classes can "implements" this
  Future<Either<Failure, AuthSession>> login({
    required String email,
    required String password,
  });

  /// Profile of the currently authenticated user (`GET /me`).
  Future<Either<Failure, CurrentUser>> getCurrentUser();

  /// Exchanges the `refresh_token` cookie for a new access token
  /// (`POST /refresh`), e.g. to silently restore a session on app boot.
  /// Returns a `Left` when there is no valid cookie to exchange (first
  /// launch, expired/revoked token) — the caller should treat that as "not
  /// logged in", not as an error to surface.
  Future<Either<Failure, AuthSession>> refreshSession();

  /// Revokes the refresh token server-side (`POST /logout`) and clears the
  /// in-memory access token regardless of whether the server call succeeds —
  /// a user asking to log out must never be left holding a token locally.
  Future<Either<Failure, void>> logout();
}
