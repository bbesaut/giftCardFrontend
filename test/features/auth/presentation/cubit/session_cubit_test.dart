import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:gift_card_front/core/error/failure.dart';
import 'package:gift_card_front/features/auth/domain/entities/current_user.dart';
import 'package:gift_card_front/features/auth/domain/entities/merchant.dart';
import 'package:gift_card_front/features/auth/domain/entities/user_role.dart';
import 'package:gift_card_front/features/auth/domain/repositories/auth_repository.dart';
import 'package:gift_card_front/features/auth/presentation/cubit/session_cubit.dart';
import 'package:gift_card_front/features/auth/presentation/cubit/session_state.dart';
import 'package:mocktail/mocktail.dart';

class _MockAuthRepository extends Mock implements AuthRepository {}

void main() {
  late _MockAuthRepository authRepository;

  const user = CurrentUser(
    userId: 42,
    email: 'owner@example.com',
    role: UserRole.merchant,
    owner: true,
    merchant: Merchant(id: 7, name: 'Finovago Demo Merchant'),
  );

  setUp(() {
    authRepository = _MockAuthRepository();
  });

  test('initial state is SessionState.initial', () {
    expect(SessionCubit(authRepository).state, const SessionState.initial());
  });

  blocTest<SessionCubit, SessionState>(
    'loadCurrentUser emits [loading, authenticated] when the repository returns a Right',
    build: () {
      when(() => authRepository.getCurrentUser())
          .thenAnswer((_) async => const Right(user));
      return SessionCubit(authRepository);
    },
    act: (cubit) => cubit.loadCurrentUser(),
    expect: () => [
      const SessionState.loading(),
      const SessionState.authenticated(user),
    ],
  );

  blocTest<SessionCubit, SessionState>(
    'loadCurrentUser emits [loading, unauthenticated] when the repository returns a Left',
    build: () {
      when(() => authRepository.getCurrentUser()).thenAnswer(
        (_) async =>
            const Left(UnauthorizedFailure('Invalid or expired token')),
      );
      return SessionCubit(authRepository);
    },
    act: (cubit) => cubit.loadCurrentUser(),
    expect: () => [
      const SessionState.loading(),
      const SessionState.unauthenticated(),
    ],
  );

  blocTest<SessionCubit, SessionState>(
    'logout emits unauthenticated after calling the repository',
    build: () {
      when(() => authRepository.logout())
          .thenAnswer((_) async => const Right(null));
      return SessionCubit(authRepository);
    },
    act: (cubit) => cubit.logout(),
    expect: () => [const SessionState.unauthenticated()],
    verify: (_) => verify(() => authRepository.logout()).called(1),
  );

  blocTest<SessionCubit, SessionState>(
    'logout still emits unauthenticated even if the repository call fails',
    build: () {
      when(() => authRepository.logout()).thenAnswer(
        (_) async => const Left(UnauthorizedFailure('Refresh token not found')),
      );
      return SessionCubit(authRepository);
    },
    act: (cubit) => cubit.logout(),
    expect: () => [const SessionState.unauthenticated()],
  );
}
