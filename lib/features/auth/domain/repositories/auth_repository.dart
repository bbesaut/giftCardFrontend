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

  /// Revokes the refresh token server-side (`POST /logout`) and clears the
  /// in-memory access token regardless of whether the server call succeeds —
  /// a user asking to log out must never be left holding a token locally.
  Future<Either<Failure, void>> logout();
}
