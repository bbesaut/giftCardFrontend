import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gift_card_front/core/di/service_locator.dart';
import 'package:gift_card_front/features/auth/domain/entities/current_user.dart';
import 'package:gift_card_front/features/auth/domain/entities/merchant.dart';
import 'package:gift_card_front/features/auth/domain/entities/user_role.dart';
import 'package:gift_card_front/features/auth/presentation/cubit/login_cubit.dart';
import 'package:gift_card_front/features/auth/presentation/cubit/login_state.dart';
import 'package:gift_card_front/features/auth/presentation/cubit/session_cubit.dart';
import 'package:gift_card_front/features/auth/presentation/cubit/session_state.dart';
import 'package:gift_card_front/features/auth/presentation/pages/login_page.dart';
import 'package:gift_card_front/features/home/presentation/home_page.dart';
import 'package:gift_card_front/features/home/presentation/widgets/current_user_summary.dart';
import 'package:gift_card_front/features/home/presentation/widgets/logout_button.dart';
import 'package:mocktail/mocktail.dart';

class _MockSessionCubit extends MockCubit<SessionState>
    implements SessionCubit {}

class _MockLoginCubit extends MockCubit<LoginState> implements LoginCubit {}

Widget _wrap(SessionCubit cubit) {
  return MaterialApp(
    home: BlocProvider<SessionCubit>.value(
      value: cubit,
      child: const HomePage(),
    ),
  );
}

void main() {
  // HomePage is no longer the app's entry point (that's LoginPage now, see
  // app.dart) - it's reached after a successful login, so it's tested in
  // isolation rather than through GiftCardApp.
  late _MockSessionCubit cubit;

  setUp(() {
    cubit = _MockSessionCubit();

    // HomePage resolves a fresh LoginCubit from getIt when it navigates
    // back to LoginPage on logout - same composition-boundary pattern as
    // app.dart.
    final loginCubit = _MockLoginCubit();
    when(() => loginCubit.state).thenReturn(const LoginState.initial());
    getIt.registerFactory<LoginCubit>(() => loginCubit);
  });

  tearDown(() => getIt.reset());

  testWidgets('shows the app title in the app bar', (tester) async {
    when(() => cubit.state).thenReturn(const SessionState.initial());

    await tester.pumpWidget(_wrap(cubit));

    expect(find.byType(HomePage), findsOneWidget);
    expect(find.text(HomePage.title), findsOneWidget);
  });

  testWidgets('shows a loading indicator while the profile is being fetched', (
    tester,
  ) async {
    when(() => cubit.state).thenReturn(const SessionState.loading());

    await tester.pumpWidget(_wrap(cubit));

    expect(find.byType(CircularProgressIndicator), findsOneWidget);
  });

  testWidgets('shows the email and merchant name once authenticated', (
    tester,
  ) async {
    when(() => cubit.state).thenReturn(
      const SessionState.authenticated(
        CurrentUser(
          userId: 42,
          email: 'owner@example.com',
          role: UserRole.merchant,
          owner: true,
          merchant: Merchant(id: 7, name: 'Finovago Demo Merchant'),
        ),
      ),
    );

    await tester.pumpWidget(_wrap(cubit));

    expect(find.text('Finovago Demo Merchant'), findsOneWidget);
    expect(find.text('owner@example.com'), findsOneWidget);
  });

  testWidgets('renders the user badge and the logout button in the app bar', (
    tester,
  ) async {
    when(() => cubit.state).thenReturn(
      const SessionState.authenticated(
        CurrentUser(
          userId: 42,
          email: 'owner@example.com',
          role: UserRole.merchant,
          owner: true,
          merchant: Merchant(id: 7, name: 'Finovago Demo Merchant'),
        ),
      ),
    );

    await tester.pumpWidget(_wrap(cubit));

    final appBar = find.byType(AppBar);
    expect(
      find.descendant(of: appBar, matching: find.byType(CurrentUserSummary)),
      findsOneWidget,
    );
    expect(
      find.descendant(of: appBar, matching: find.byType(LogoutButton)),
      findsOneWidget,
    );
  });

  testWidgets('tapping the logout button calls SessionCubit.logout', (
    tester,
  ) async {
    when(() => cubit.state).thenReturn(const SessionState.initial());
    when(() => cubit.logout()).thenAnswer((_) async {});

    await tester.pumpWidget(_wrap(cubit));
    await tester.tap(find.byIcon(Icons.logout));

    verify(() => cubit.logout()).called(1);
  });

  testWidgets(
    'navigates back to LoginPage when the session becomes unauthenticated',
    (tester) async {
      whenListen(
        cubit,
        Stream.fromIterable([const SessionState.unauthenticated()]),
        initialState: const SessionState.initial(),
      );

      await tester.pumpWidget(_wrap(cubit));
      await tester.pumpAndSettle();

      expect(find.byType(LoginPage), findsOneWidget);
      expect(find.byType(HomePage), findsNothing);
    },
  );
}
