import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gift_card_front/features/auth/data/datasources/auth_api_client.dart';
import 'package:gift_card_front/features/auth/data/dtos/login_request_dto.dart';
import 'package:mocktail/mocktail.dart';

class _MockDio extends Mock implements Dio {}

void main() {
  late _MockDio dio;
  late AuthApiClient client;

  setUp(() {
    dio = _MockDio();
    client = AuthApiClient(dio);
  });

  test('login posts the serialized request body to /api/v1/auth/login and parses the response', () async {
    const request = LoginRequestDto(
      email: 'user@example.com',
      password: 'secret123',
    );
    final requestOptions = RequestOptions(path: '/api/v1/auth/login');

    when(
      () => dio.post<Map<String, dynamic>>(
        '/api/v1/auth/login',
        data: request.toJson(),
      ),
    ).thenAnswer(
      (_) async => Response(
        requestOptions: requestOptions,
        statusCode: 200,
        data: {'accessToken': 'jwt.token.value'},
      ),
    );

    final response = await client.login(request);

    expect(response.accessToken, 'jwt.token.value');
  });

  test(
    'login lets a DioException propagate unchanged for the repository to map',
    () async {
      final requestOptions = RequestOptions(path: '/api/v1/auth/login');
      when(
        () => dio.post<Map<String, dynamic>>(any(), data: any(named: 'data')),
      ).thenThrow(
        DioException(
          requestOptions: requestOptions,
          response: Response(requestOptions: requestOptions, statusCode: 401),
        ),
      );

      await expectLater(
        client.login(
          const LoginRequestDto(email: 'user@example.com', password: 'wrong'),
        ),
        throwsA(isA<DioException>()),
      );
    },
  );

  test('getCurrentUser gets /api/v1/auth/me and parses the response', () async {
    final requestOptions = RequestOptions(path: '/api/v1/auth/me');
    when(() => dio.get<Map<String, dynamic>>('/api/v1/auth/me')).thenAnswer(
      (_) async => Response(
        requestOptions: requestOptions,
        statusCode: 200,
        data: {
          'userId': 42,
          'email': 'owner@example.com',
          'role': 'MERCHANT',
          'owner': true,
          'merchant': {'id': 7, 'name': 'Finovago Demo Merchant'},
        },
      ),
    );

    final dto = await client.getCurrentUser();

    expect(dto.email, 'owner@example.com');
    expect(dto.merchant?.name, 'Finovago Demo Merchant');
  });

  test('getCurrentUser lets a DioException propagate unchanged for the repository to map', () async {
    final requestOptions = RequestOptions(path: '/api/v1/auth/me');
    when(() => dio.get<Map<String, dynamic>>('/api/v1/auth/me')).thenThrow(
      DioException(
        requestOptions: requestOptions,
        response: Response(requestOptions: requestOptions, statusCode: 401),
      ),
    );

    await expectLater(client.getCurrentUser(), throwsA(isA<DioException>()));
  });

  test('refresh posts to /api/v1/auth/refresh with no body and parses the response', () async {
    final requestOptions = RequestOptions(path: '/api/v1/auth/refresh');
    when(() => dio.post<Map<String, dynamic>>('/api/v1/auth/refresh'))
        .thenAnswer(
          (_) async => Response(
            requestOptions: requestOptions,
            statusCode: 200,
            data: {'accessToken': 'new.jwt.token'},
          ),
        );

    final dto = await client.refresh();

    expect(dto.accessToken, 'new.jwt.token');
    verify(() => dio.post<Map<String, dynamic>>('/api/v1/auth/refresh'))
        .called(1);
  });

  test(
    'refresh lets a DioException propagate unchanged for the repository to map',
    () async {
      final requestOptions = RequestOptions(path: '/api/v1/auth/refresh');
      when(
        () => dio.post<Map<String, dynamic>>('/api/v1/auth/refresh'),
      ).thenThrow(
        DioException(
          requestOptions: requestOptions,
          response: Response(requestOptions: requestOptions, statusCode: 400),
        ),
      );

      await expectLater(client.refresh(), throwsA(isA<DioException>()));
    },
  );

  test('logout posts to /api/v1/auth/logout', () async {
    final requestOptions = RequestOptions(path: '/api/v1/auth/logout');
    when(() => dio.post<void>('/api/v1/auth/logout')).thenAnswer(
      (_) async => Response(requestOptions: requestOptions, statusCode: 204),
    );

    await client.logout();

    verify(() => dio.post<void>('/api/v1/auth/logout')).called(1);
  });

  test(
    'logout lets a DioException propagate unchanged for the repository to map',
    () async {
      final requestOptions = RequestOptions(path: '/api/v1/auth/logout');
      when(() => dio.post<void>('/api/v1/auth/logout')).thenThrow(
        DioException(
          requestOptions: requestOptions,
          response: Response(requestOptions: requestOptions, statusCode: 401),
        ),
      );

      await expectLater(client.logout(), throwsA(isA<DioException>()));
    },
  );
}
