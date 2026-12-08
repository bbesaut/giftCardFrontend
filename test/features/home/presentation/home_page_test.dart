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
import 'package:gift_card_front/features/gift_cards/presentation/cubit/gift_cards_cubit.dart';
import 'package:gift_card_front/features/gift_cards/presentation/cubit/gift_cards_state.dart';
import 'package:gift_card_front/features/gift_cards/presentation/pages/gift_cards_page.dart';
import 'package:gift_card_front/features/home/presentation/home_page.dart';
import 'package:gift_card_front/features/home/presentation/widgets/current_user_summary.dart';
import 'package:gift_card_front/features/home/presentation/widgets/logout_button.dart';
import 'package:gift_card_front/features/home/presentation/widgets/nav_button.dart';
import 'package:gift_card_front/features/home/presentation/widgets/nav_menu_button.dart';
import 'package:mocktail/mocktail.dart';

class _MockSessionCubit extends MockCubit<SessionState>
    implements SessionCubit {}

class _MockLoginCubit extends MockCubit<LoginState> implements LoginCubit {}

class _MockGiftCardsCubit extends MockCubit<GiftCardsState>
    implements GiftCardsCubit {}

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

    // HomePage resolves a fresh GiftCardsCubit from getIt when navigating to
    // the "Gift Cards" screen, same composition-boundary pattern.
    final giftCardsCubit = _MockGiftCardsCubit();
    when(() => giftCardsCubit.state).thenReturn(const GiftCardsState.initial());
    when(() => giftCardsCubit.loadPage(any())).thenAnswer((_) async {});
    getIt.registerFactory<GiftCardsCubit>(() => giftCardsCubit);
  });

  tearDown(() => getIt.reset());

  testWidgets('shows the home button in the app bar', (tester) async {
    when(() => cubit.state).thenReturn(const SessionState.initial());

    await tester.pumpWidget(_wrap(cubit));

    expect(find.byType(HomePage), findsOneWidget);
    expect(find.byIcon(Icons.home), findsOneWidget);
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
    expect(
      find.descendant(of: appBar, matching: find.byType(NavButton)),
      findsNWidgets(2),
    );
  });

  testWidgets('tapping "Gift Cards" in the app bar shows GiftCardsPage', (
    tester,
  ) async {
    when(() => cubit.state).thenReturn(const SessionState.initial());

    await tester.pumpWidget(_wrap(cubit));
    await tester.tap(find.text('GIFT CARDS'));
    // A single pump is enough: this just swaps HomePage's body via
    // setState, no route push/transition involved - not pumpAndSettle,
    // since GiftCardsPage's mocked state is GiftCardsInitial, which
    // renders an indeterminate CircularProgressIndicator whose repeating
    // animation never settles.
    await tester.pump();

    expect(find.byType(GiftCardsPage), findsOneWidget);
    // The app bar (nav buttons, user badge, logout) stays on screen.
    expect(find.byType(AppBar), findsOneWidget);
    expect(find.byType(NavButton), findsNWidgets(2));
  });

  testWidgets('tapping the home button returns to the welcome section', (
    tester,
  ) async {
    when(() => cubit.state).thenReturn(const SessionState.initial());

    await tester.pumpWidget(_wrap(cubit));
    await tester.tap(find.text('GIFT CARDS'));
    await tester.pump();
    expect(find.byType(GiftCardsPage), findsOneWidget);

    await tester.tap(find.byIcon(Icons.home));
    await tester.pump();

    expect(find.byType(GiftCardsPage), findsNothing);
    expect(find.text('Welcome back!'), findsOneWidget);
  });

  testWidgets('collapses nav buttons into a dropdown menu on a narrow screen', (
    tester,
  ) async {
    when(() => cubit.state).thenReturn(const SessionState.initial());
    // Below HomePage's 600-wide breakpoint, but still wide enough that
    // GiftCardsPage's own header row doesn't overflow - that's a
    // pre-existing, unrelated layout issue on very narrow screens.
    tester.view.physicalSize = const Size(500, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(_wrap(cubit));

    expect(find.byType(NavMenuButton), findsOneWidget);
    expect(find.byType(NavButton), findsNothing);

    await tester.tap(find.byType(NavMenuButton));
    await tester.pumpAndSettle();
    await tester.tap(find.text('GIFT CARDS'));
    // Not pumpAndSettle: GiftCardsPage's mocked state is GiftCardsInitial,
    // which renders an indeterminate CircularProgressIndicator whose
    // repeating animation never settles.
    await tester.pump();

    expect(find.byType(GiftCardsPage), findsOneWidget);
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
