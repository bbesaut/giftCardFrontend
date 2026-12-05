import 'package:dio/dio.dart';

import '../dtos/current_user_response_dto.dart';
import '../dtos/login_request_dto.dart';
import '../dtos/login_response_dto.dart';

/// Thin wrapper around Dio: raw HTTP, zero business logic, zero error
/// mapping. Lets [DioException] propagate — the repository maps it to a
/// `Failure`.
class AuthApiClient {
  AuthApiClient(this._dio);

  final Dio _dio;

  Future<LoginResponseDto> login(LoginRequestDto request) async {
    // the http call
    final response = await _dio.post<Map<String, dynamic>>(
      '/api/v1/auth/login',
      data: request.toJson(),
    );
    return LoginResponseDto.fromJson(
      response.data!,
    ); // ! = is not gonna be null
  }

  Future<CurrentUserResponseDto> getCurrentUser() async {
    final response = await _dio.get<Map<String, dynamic>>('/api/v1/auth/me');
    return CurrentUserResponseDto.fromJson(response.data!);
  }

  /// Exchanges the `refresh_token` cookie for a new access token. No body to
  /// send: the cookie is attached automatically (web: by the browser;
  /// desktop/mobile: by `RefreshCookieInterceptor`, which re-attaches it
  /// from encrypted storage — see CLAUDE.md). Response shape is identical to
  /// [login]'s.
  Future<LoginResponseDto> refresh() async {
    final response = await _dio.post<Map<String, dynamic>>(
      '/api/v1/auth/refresh',
    );
    return LoginResponseDto.fromJson(response.data!);
  }

  Future<void> logout() async {
    await _dio.post<void>('/api/v1/auth/logout');
  }
}
