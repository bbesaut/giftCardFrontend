import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/di/service_locator.dart';
import '../../auth/presentation/cubit/login_cubit.dart';
import '../../auth/presentation/cubit/session_cubit.dart';
import '../../auth/presentation/cubit/session_state.dart';
import '../../auth/presentation/pages/login_page.dart';
import 'widgets/current_user_summary.dart';
import 'widgets/logout_button.dart';

class HomePage extends StatelessWidget {
  const HomePage({super.key});

  static const String title = 'Gift Card Service';

  @override
  Widget build(BuildContext context) {
    return BlocListener<SessionCubit, SessionState>(
      // Logout clears the session but doesn't navigate on its own (that's
      // not SessionCubit's job) - send the user back to LoginPage here,
      // clearing the stack so "back" can't return to a logged-out HomePage.
      listener: (context, state) {
        if (state is SessionUnauthenticated) {
          Navigator.of(context).pushAndRemoveUntil(
            MaterialPageRoute(
              builder: (_) => BlocProvider<LoginCubit>(
                create: (_) => getIt<LoginCubit>(),
                child: const LoginPage(),
              ),
            ),
            (route) => false,
          );
        }
      },
      child: Scaffold(
        appBar: AppBar(
          title: const Text(title),
          actions: const [
            CurrentUserSummary(),
            SizedBox(width: 12),
            LogoutButton(),
            SizedBox(width: 8),
          ],
        ),
        body: const Center(child: Text('Welcome back!')),
      ),
    );
  }
}
