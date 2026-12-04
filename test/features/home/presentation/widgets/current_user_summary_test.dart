import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gift_card_front/core/theme/app_theme.dart';
import 'package:gift_card_front/features/auth/domain/entities/current_user.dart';
import 'package:gift_card_front/features/auth/domain/entities/merchant.dart';
import 'package:gift_card_front/features/auth/domain/entities/user_role.dart';
import 'package:gift_card_front/features/auth/presentation/cubit/session_cubit.dart';
import 'package:gift_card_front/features/auth/presentation/cubit/session_state.dart';
import 'package:gift_card_front/features/home/presentation/widgets/current_user_summary.dart';
import 'package:mocktail/mocktail.dart';

class _MockSessionCubit extends MockCubit<SessionState>
    implements SessionCubit {}

Widget _wrap(SessionCubit cubit) {
  return MaterialApp(
    theme: AppTheme.light,
    home: BlocProvider<SessionCubit>.value(
      value: cubit,
      child: const Scaffold(body: CurrentUserSummary()),
    ),
  );
}

void main() {
  late _MockSessionCubit cubit;

  setUp(() => cubit = _MockSessionCubit());

  testWidgets('shows a small spinner while the profile is being fetched', (
    tester,
  ) async {
    when(() => cubit.state).thenReturn(const SessionState.loading());

    await tester.pumpWidget(_wrap(cubit));

    expect(find.byType(CircularProgressIndicator), findsOneWidget);
  });

  testWidgets(
    'shows the merchant name, its initial and the email for a merchant user',
    (tester) async {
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
      expect(find.text('F'), findsOneWidget);
    },
  );

  testWidgets(
    'falls back to "Admin" and its initial when the user has no merchant',
    (tester) async {
      when(() => cubit.state).thenReturn(
        const SessionState.authenticated(
          CurrentUser(
            userId: 1,
            email: 'admin@example.com',
            role: UserRole.admin,
            owner: false,
          ),
        ),
      );

      await tester.pumpWidget(_wrap(cubit));

      expect(find.text('Admin'), findsOneWidget);
      expect(find.text('admin@example.com'), findsOneWidget);
      expect(find.text('A'), findsOneWidget);
    },
  );

  testWidgets('renders nothing before a session is known', (tester) async {
    when(() => cubit.state).thenReturn(const SessionState.initial());

    await tester.pumpWidget(_wrap(cubit));

    expect(find.byType(Text), findsNothing);
    expect(find.byType(CircularProgressIndicator), findsNothing);
  });
}
