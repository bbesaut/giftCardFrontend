import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gift_card_front/core/di/service_locator.dart';
import 'package:gift_card_front/core/network/auth_session_store.dart';
import 'package:gift_card_front/core/network/refresh_token_store.dart';
import 'package:gift_card_front/core/network/token_refresh_interceptor.dart';
import 'package:gift_card_front/features/auth/data/datasources/auth_api_client.dart';
import 'package:gift_card_front/features/auth/domain/repositories/auth_repository.dart';
import 'package:gift_card_front/features/auth/presentation/cubit/login_cubit.dart';
import 'package:gift_card_front/features/auth/presentation/cubit/session_cubit.dart';

void main() {
  tearDown(() => getIt.reset());

  test(
    'registers every dependency LoginCubit needs, resolvable end to end',
    () {
      configureDependencies();

      expect(getIt<Dio>(), isA<Dio>());
      expect(getIt<AuthSessionStore>(), isA<AuthSessionStore>());
      expect(getIt<RefreshTokenStore>(), isA<RefreshTokenStore>());
      expect(getIt<AuthApiClient>(), isA<AuthApiClient>());
      expect(getIt<AuthRepository>(), isA<AuthRepository>());

      final cubit = getIt<LoginCubit>();
      addTearDown(cubit.close);
      expect(cubit, isA<LoginCubit>());
    },
  );

  test('Dio and AuthSessionStore are shared singletons, LoginCubit is a fresh instance per screen', () {
    configureDependencies();

    expect(getIt<Dio>(), same(getIt<Dio>()));
    expect(getIt<AuthSessionStore>(), same(getIt<AuthSessionStore>()));
    expect(getIt<RefreshTokenStore>(), same(getIt<RefreshTokenStore>()));

    final first = getIt<LoginCubit>();
    final second = getIt<LoginCubit>();
    addTearDown(first.close);
    addTearDown(second.close);
    expect(first, isNot(same(second)));
  });

  test('wires TokenRefreshInterceptor last, after AuthInterceptor and '
      'RefreshCookieInterceptor, so it is the one that sees a 401 (see its own '
      'doc on Dio\'s FIFO interceptor order)', () {
    configureDependencies();

    final dio = getIt<Dio>();

    expect(dio.interceptors.last, isA<TokenRefreshInterceptor>());
  });

  test('TokenRefreshInterceptor resolves SessionCubit through a deferred '
      'lookup, with no dependency cycle at Dio construction time', () {
    configureDependencies();

    getIt<Dio>(); // builds the interceptor, deferring the SessionCubit lookup

    expect(getIt<SessionCubit>(), isA<SessionCubit>());
  });
}
