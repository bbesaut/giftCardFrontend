import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gift_card_front/app.dart';
import 'package:gift_card_front/core/di/service_locator.dart';
import 'package:gift_card_front/features/auth/presentation/cubit/login_cubit.dart';
import 'package:gift_card_front/features/auth/presentation/cubit/login_state.dart';
import 'package:gift_card_front/features/auth/presentation/cubit/session_cubit.dart';
import 'package:gift_card_front/features/auth/presentation/cubit/session_state.dart';
import 'package:gift_card_front/features/auth/presentation/pages/login_page.dart';
import 'package:mocktail/mocktail.dart';

class _MockLoginCubit extends MockCubit<LoginState> implements LoginCubit {}

class _MockSessionCubit extends MockCubit<SessionState>
    implements SessionCubit {}

void main() {
  tearDown(() => getIt.reset());

  testWidgets('shows the login page on startup', (tester) async {
    final cubit = _MockLoginCubit();
    when(() => cubit.state).thenReturn(const LoginState.initial());
    getIt.registerFactory<LoginCubit>(() => cubit);

    final sessionCubit = _MockSessionCubit();
    when(() => sessionCubit.state).thenReturn(const SessionState.initial());
    getIt.registerLazySingleton<SessionCubit>(() => sessionCubit);

    await tester.pumpWidget(const GiftCardApp());

    expect(find.byType(LoginPage), findsOneWidget);
  });
}
