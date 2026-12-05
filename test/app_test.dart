import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gift_card_front/app.dart';
import 'package:gift_card_front/core/di/service_locator.dart';
import 'package:gift_card_front/features/auth/domain/entities/current_user.dart';
import 'package:gift_card_front/features/auth/domain/entities/user_role.dart';
import 'package:gift_card_front/features/auth/presentation/cubit/login_cubit.dart';
import 'package:gift_card_front/features/auth/presentation/cubit/login_state.dart';
import 'package:gift_card_front/features/auth/presentation/cubit/session_cubit.dart';
import 'package:gift_card_front/features/auth/presentation/cubit/session_state.dart';
import 'package:gift_card_front/features/auth/presentation/pages/login_page.dart';
import 'package:gift_card_front/features/home/presentation/home_page.dart';
import 'package:mocktail/mocktail.dart';

class _MockLoginCubit extends MockCubit<LoginState> implements LoginCubit {}

class _MockSessionCubit extends MockCubit<SessionState>
    implements SessionCubit {}

void main() {
  late _MockSessionCubit sessionCubit;

  setUp(() {
    final loginCubit = _MockLoginCubit();
    when(() => loginCubit.state).thenReturn(const LoginState.initial());
    getIt.registerFactory<LoginCubit>(() => loginCubit);

    sessionCubit = _MockSessionCubit();
    when(() => sessionCubit.restoreSession()).thenAnswer((_) async {});
    getIt.registerLazySingleton<SessionCubit>(() => sessionCubit);
  });

  tearDown(() => getIt.reset());

  testWidgets('calls SessionCubit.restoreSession once on startup', (
    tester,
  ) async {
    when(() => sessionCubit.state).thenReturn(const SessionState.initial());

    await tester.pumpWidget(const GiftCardApp());

    verify(() => sessionCubit.restoreSession()).called(1);
  });

  testWidgets('shows a loading indicator while the session is being restored', (
    tester,
  ) async {
    when(() => sessionCubit.state).thenReturn(const SessionState.initial());

    await tester.pumpWidget(const GiftCardApp());

    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.byType(LoginPage), findsNothing);
    expect(find.byType(HomePage), findsNothing);
  });

  testWidgets(
    'shows the login page once restoring the session fails (no valid refresh cookie)',
    (tester) async {
      when(() => sessionCubit.state)
          .thenReturn(const SessionState.unauthenticated());

      await tester.pumpWidget(const GiftCardApp());

      expect(find.byType(LoginPage), findsOneWidget);
      expect(find.byType(HomePage), findsNothing);
    },
  );

  testWidgets('shows the home page once the session is restored', (
    tester,
  ) async {
    when(() => sessionCubit.state).thenReturn(
      const SessionState.authenticated(
        CurrentUser(
          userId: 42,
          email: 'owner@example.com',
          role: UserRole.merchant,
          owner: true,
          merchant: null,
        ),
      ),
    );

    await tester.pumpWidget(const GiftCardApp());

    expect(find.byType(HomePage), findsOneWidget);
    expect(find.byType(LoginPage), findsNothing);
  });
}
