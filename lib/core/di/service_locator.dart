import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:get_it/get_it.dart';

import '../../features/auth/data/datasources/auth_api_client.dart';
import '../../features/auth/data/repositories/auth_repository_impl.dart';
import '../../features/auth/domain/repositories/auth_repository.dart';
import '../../features/auth/presentation/cubit/login_cubit.dart';
import '../../features/auth/presentation/cubit/session_cubit.dart';
import '../../features/gift_cards/data/datasources/gift_card_api_client.dart';
import '../../features/gift_cards/data/repositories/gift_card_repository_impl.dart';
import '../../features/gift_cards/domain/repositories/gift_card_repository.dart';
import '../../features/gift_cards/presentation/cubit/gift_cards_cubit.dart';
import '../network/auth_interceptor.dart';
import '../network/auth_session_store.dart';
import '../network/dio_client.dart';
import '../network/refresh_cookie_interceptor.dart';
import '../network/refresh_token_store.dart';
import '../network/token_refresh_interceptor.dart';

final getIt = GetIt.instance; // getIt = centralize DI of the app

/// Registers every dependency the app needs. Called once from `main()`.
/// Resolution (`getIt<T>()`) happens at each feature's composition boundary
/// (a route's `BlocProvider`), not scattered through business logic.
void configureDependencies() {
  // we declare here all the dependencies as singletons or factories
  getIt.registerLazySingleton<AuthSessionStore>(AuthSessionStore.new); // GetIt registers an AuthSessionStore when someone needs it fore the first time (when this happen, call ...)
  // Registered on every platform (web included) so AuthRepositoryImpl can
  // depend on it unconditionally; on web it is simply never written to
  // (see the RefreshCookieInterceptor wiring below).
  getIt.registerLazySingleton<RefreshTokenStore>(RefreshTokenStore.new);
  getIt.registerLazySingleton<Dio>(() {
    // care here, the order where interceptors are added counts. Each request from this Dio will first find AuthInterceptor.onRequest, then RefreshCookieInterceptor.onRequest, ...
    final dio = createDioClient()..interceptors.add(AuthInterceptor(getIt()));
    // Only non-web platforms need this: Dio's `io` adapter keeps no cookie
    // jar at all (see CLAUDE.md), and on web the cookie is already handled
    // by the browser (Set-Cookie is not even readable from JS there).
    if (!kIsWeb) {
      dio.interceptors.add(RefreshCookieInterceptor(getIt()));
    }
    // Added last on purpose: see TokenRefreshInterceptor's own doc on Dio's
    // FIFO interceptor order. `() => dio` and `() => getIt<SessionCubit>()`
    // are both deferred: `dio` is still being built right here, and
    // SessionCubit (via AuthRepository) depends on this same Dio singleton -
    // resolving either eagerly would be a dependency cycle.
    dio.interceptors.add(
      TokenRefreshInterceptor(
        getIt(),
        getIt(),
        () => dio,
        () => getIt<SessionCubit>().expireSession(),
      ),
    );
    return dio;
  }); // Dio built from the pure config, then given the interceptors that attach the in-memory access token, (non-web) the refresh cookie, and the 401-refresh-then-retry logic to outgoing requests.

  getIt.registerLazySingleton<AuthApiClient>(() => AuthApiClient(getIt()));
  getIt.registerLazySingleton<AuthRepository>(
    () => AuthRepositoryImpl(getIt(), getIt(), getIt()),
  );

  // Factory, not singleton: a Cubit is scoped to the screen that owns it
  getIt.registerFactory<LoginCubit>(
    () => LoginCubit(getIt()),
  ); // when someone calls a logincubit,
  // getIt() = find me the dependency i need here

  // Singleton, not factory: "who is logged in" must survive navigation away
  // from the login screen, unlike LoginCubit above.
  getIt.registerLazySingleton<SessionCubit>(() => SessionCubit(getIt()));

  getIt.registerLazySingleton<GiftCardApiClient>(
    () => GiftCardApiClient(getIt()),
  );
  getIt.registerLazySingleton<GiftCardRepository>(
    () => GiftCardRepositoryImpl(getIt()),
  );

  // Factory, not singleton: scoped to the gift cards screen, same reasoning
  // as LoginCubit above.
  getIt.registerFactory<GiftCardsCubit>(() => GiftCardsCubit(getIt()));
}
