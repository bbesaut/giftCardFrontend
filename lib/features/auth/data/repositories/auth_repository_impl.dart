import 'package:dio/dio.dart';
import 'package:fpdart/fpdart.dart';

import '../../../../core/error/failure.dart';
import '../../../../core/network/auth_session_store.dart';
import '../../../../core/network/dio_failure_mapper.dart';
import '../../../../core/network/refresh_token_store.dart';
import '../../domain/entities/auth_session.dart';
import '../../domain/entities/current_user.dart';
import '../../domain/entities/merchant.dart';
import '../../domain/entities/user_role.dart';
import '../../domain/repositories/auth_repository.dart';
import '../datasources/auth_api_client.dart';
import '../dtos/current_user_response_dto.dart';
import '../dtos/login_request_dto.dart';

class AuthRepositoryImpl implements AuthRepository {
  AuthRepositoryImpl(
    this._apiClient,
    this._sessionStore,
    this._refreshTokenStore,
  );

  final AuthApiClient _apiClient;
  final AuthSessionStore _sessionStore;
  final RefreshTokenStore _refreshTokenStore;

  @override
  Future<Either<Failure, AuthSession>> login({
    required String email,
    required String password,
  }) async {
    try {
      final response = await _apiClient.login(
        LoginRequestDto(email: email, password: password),
      );
      _sessionStore.save(response.accessToken);
      return Right(AuthSession(accessToken: response.accessToken));
    } on DioException catch (e) {
      return Left(mapDioExceptionToFailure(e));
    }
  }

  @override
  Future<Either<Failure, AuthSession>> refreshSession() async {
    try {
      final response = await _apiClient.refresh();
      _sessionStore.save(response.accessToken);
      return Right(AuthSession(accessToken: response.accessToken));
    } on DioException catch (e) {
      return Left(mapDioExceptionToFailure(e));
    }
  }

  @override
  Future<Either<Failure, CurrentUser>> getCurrentUser() async {
    try {
      final dto = await _apiClient.getCurrentUser();
      return Right(_toCurrentUser(dto));
    } on DioException catch (e) {
      // timeout, connection error, request canceled (according to the dio_client.dart rules)
      return Left(mapDioExceptionToFailure(e));
    } on FormatException catch (e) {
      // bad data format (ex: date expected, string received)
      return Left(UnknownFailure(e.message));
    }
  }

  @override
  Future<Either<Failure, void>> logout() async {
    try {
      await _apiClient.logout();
      _sessionStore.clear();
      await _refreshTokenStore.clear();
      return const Right(null);
    } on DioException catch (e) {
      // Local session is cleared even if the server call fails: a user
      // asking to log out must never be left holding a token locally, in
      // memory or on disk.
      _sessionStore.clear();
      await _refreshTokenStore.clear();
      return Left(mapDioExceptionToFailure(e));
    }
  }

  CurrentUser _toCurrentUser(CurrentUserResponseDto dto) {
    return CurrentUser(
      userId: dto.userId,
      email: dto.email,
      role: _parseRole(dto.role),
      owner: dto.owner,
      merchant: dto.merchant == null
          ? null
          : Merchant(id: dto.merchant!.id, name: dto.merchant!.name),
    );
  }

  UserRole _parseRole(String role) {
    switch (role) {
      case 'ADMIN':
        return UserRole.admin;
      case 'MERCHANT':
        return UserRole.merchant;
      default:
        throw FormatException('Unknown role "$role" in GET /me response.');
    }
  }
}
