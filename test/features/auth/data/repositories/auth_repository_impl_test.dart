import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gift_card_front/core/error/failure.dart';
import 'package:gift_card_front/core/network/auth_session_store.dart';
import 'package:gift_card_front/features/auth/data/datasources/auth_api_client.dart';
import 'package:gift_card_front/features/auth/data/dtos/current_user_response_dto.dart';
import 'package:gift_card_front/features/auth/data/dtos/login_request_dto.dart';
import 'package:gift_card_front/features/auth/data/dtos/login_response_dto.dart';
import 'package:gift_card_front/features/auth/data/dtos/merchant_summary_dto.dart';
import 'package:gift_card_front/core/network/refresh_token_store.dart';
import 'package:gift_card_front/features/auth/data/repositories/auth_repository_impl.dart';
import 'package:gift_card_front/features/auth/domain/entities/user_role.dart';
import 'package:mocktail/mocktail.dart';

class _MockAuthApiClient extends Mock implements AuthApiClient {}

class _MockRefreshTokenStore extends Mock implements RefreshTokenStore {}

void main() {
  late _MockAuthApiClient apiClient;
  late AuthSessionStore sessionStore;
  late _MockRefreshTokenStore refreshTokenStore;
  late AuthRepositoryImpl repository;

  setUpAll(() {
    registerFallbackValue(
      const LoginRequestDto(
        email: 'fallback@example.com',
        password: 'fallback',
      ),
    );
  });

  setUp(() {
    apiClient = _MockAuthApiClient();
    sessionStore = AuthSessionStore();
    refreshTokenStore = _MockRefreshTokenStore();
    when(() => refreshTokenStore.clear()).thenAnswer((_) async {});
    repository = AuthRepositoryImpl(apiClient, sessionStore, refreshTokenStore);
  });

  test('on success, returns the AuthSession and saves the access token in the session store', () async {
    when(() => apiClient.login(any())).thenAnswer(
      (_) async => const LoginResponseDto(accessToken: 'jwt.token.value'),
    );

    final result = await repository.login(
      email: 'user@example.com',
      password: 'secret123',
    );

    expect(result.getRight().toNullable()?.accessToken, 'jwt.token.value');
    expect(sessionStore.accessToken, 'jwt.token.value');
  });

  test('on a DioException, returns the mapped Failure and does not touch the session store', () async {
    final requestOptions = RequestOptions(path: '/api/v1/auth/login');
    when(() => apiClient.login(any())).thenThrow(
      DioException(
        requestOptions: requestOptions,
        response: Response(
          requestOptions: requestOptions,
          statusCode: 401,
          data: {
            'error': 'Unauthorized',
            'message': 'Invalid email or password',
          },
        ),
      ),
    );

    final result = await repository.login(
      email: 'user@example.com',
      password: 'wrong',
    );

    expect(result.getLeft().toNullable(), isA<UnauthorizedFailure>());
    expect(sessionStore.isAuthenticated, isFalse);
  });

  test('refreshSession on success returns the AuthSession and saves the access token in the session store', () async {
    when(() => apiClient.refresh()).thenAnswer(
      (_) async => const LoginResponseDto(accessToken: 'new.jwt.token'),
    );

    final result = await repository.refreshSession();

    expect(result.getRight().toNullable()?.accessToken, 'new.jwt.token');
    expect(sessionStore.accessToken, 'new.jwt.token');
  });

  test('refreshSession on a DioException returns the mapped Failure and leaves the session store untouched', () async {
    final requestOptions = RequestOptions(path: '/api/v1/auth/refresh');
    when(() => apiClient.refresh()).thenThrow(
      DioException(
        requestOptions: requestOptions,
        response: Response(
          requestOptions: requestOptions,
          statusCode: 400,
          data: {
            'error': 'Bad Request',
            'message': 'Refresh token cookie is missing',
          },
        ),
      ),
    );

    final result = await repository.refreshSession();

    expect(result.isLeft(), isTrue);
    expect(sessionStore.isAuthenticated, isFalse);
  });

  test(
    'getCurrentUser maps the DTO to a CurrentUser with its merchant',
    () async {
      when(() => apiClient.getCurrentUser()).thenAnswer(
        (_) async => const CurrentUserResponseDto(
          userId: 42,
          email: 'owner@example.com',
          role: 'MERCHANT',
          owner: true,
          merchant: MerchantSummaryDto(id: 7, name: 'Finovago Demo Merchant'),
        ),
      );

      final result = await repository.getCurrentUser();

      final user = result.getRight().toNullable();
      expect(user?.userId, 42);
      expect(user?.email, 'owner@example.com');
      expect(user?.role, UserRole.merchant);
      expect(user?.owner, isTrue);
      expect(user?.merchant?.id, 7);
      expect(user?.merchant?.name, 'Finovago Demo Merchant');
    },
  );

  test('getCurrentUser maps a null merchant for an admin user', () async {
    when(() => apiClient.getCurrentUser()).thenAnswer(
      (_) async => const CurrentUserResponseDto(
        userId: 1,
        email: 'admin@example.com',
        role: 'ADMIN',
        owner: false,
        merchant: null,
      ),
    );

    final result = await repository.getCurrentUser();

    final user = result.getRight().toNullable();
    expect(user?.role, UserRole.admin);
    expect(user?.merchant, isNull);
  });

  test(
    'getCurrentUser returns an UnknownFailure for an unrecognized role',
    () async {
      when(() => apiClient.getCurrentUser()).thenAnswer(
        (_) async => const CurrentUserResponseDto(
          userId: 1,
          email: 'weird@example.com',
          role: 'SUPERUSER',
          owner: false,
        ),
      );

      final result = await repository.getCurrentUser();

      expect(result.getLeft().toNullable(), isA<UnknownFailure>());
    },
  );

  test('getCurrentUser on a DioException returns the mapped Failure', () async {
    final requestOptions = RequestOptions(path: '/api/v1/auth/me');
    when(() => apiClient.getCurrentUser()).thenThrow(
      DioException(
        requestOptions: requestOptions,
        response: Response(requestOptions: requestOptions, statusCode: 401),
      ),
    );

    final result = await repository.getCurrentUser();

    expect(result.getLeft().toNullable(), isA<UnauthorizedFailure>());
  });

  test(
    'logout on success clears the session store and the refresh token store',
    () async {
      sessionStore.save('jwt.token.value');
      when(() => apiClient.logout()).thenAnswer((_) async {});

      final result = await repository.logout();

      expect(result.isRight(), isTrue);
      expect(sessionStore.isAuthenticated, isFalse);
      verify(() => refreshTokenStore.clear()).called(1);
    },
  );

  test('logout on a DioException still clears both stores and returns the mapped Failure', () async {
    sessionStore.save('jwt.token.value');
    final requestOptions = RequestOptions(path: '/api/v1/auth/logout');
    when(() => apiClient.logout()).thenThrow(
      DioException(
        requestOptions: requestOptions,
        response: Response(requestOptions: requestOptions, statusCode: 401),
      ),
    );

    final result = await repository.logout();

    expect(result.getLeft().toNullable(), isA<UnauthorizedFailure>());
    expect(sessionStore.isAuthenticated, isFalse);
    verify(() => refreshTokenStore.clear()).called(1);
  });
}
