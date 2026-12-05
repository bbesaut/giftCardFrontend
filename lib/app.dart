import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'core/di/service_locator.dart';
import 'core/theme/app_theme.dart';
import 'features/auth/presentation/cubit/login_cubit.dart';
import 'features/auth/presentation/cubit/session_cubit.dart';
import 'features/auth/presentation/cubit/session_state.dart';
import 'features/auth/presentation/pages/login_page.dart';
import 'features/home/presentation/home_page.dart';

class GiftCardApp extends StatelessWidget {
  const GiftCardApp({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider<SessionCubit>(
      // Provided above MaterialApp (not scoped to a single page, unlike
      // LoginCubit below): HomePage and every later screen reads "who is
      // logged in" from here, so it must outlive the login screen.
      create: (_) => getIt<SessionCubit>(),
      child: MaterialApp(
        title: 'Gift Card Service',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        home: const SessionGate(),
      ),
    );
  }
}

/// Root screen shown at startup. Lives here, not under a feature, because it
/// composes two features (auth and home) to decide which one to show -
/// exactly the composition root's job, same as the `BlocProvider`s above.
///
/// Silently tries to restore a session via the `refresh_token` cookie
/// (`SessionCubit.restoreSession`) before deciding: a web page reload (or,
/// on desktop/mobile, nothing yet - see CLAUDE.md) should not force the user
/// back through the login form if that cookie is still valid.
class SessionGate extends StatefulWidget {
  const SessionGate({super.key});

  @override
  State<SessionGate> createState() => _SessionGateState();
}

class _SessionGateState extends State<SessionGate> {
  @override
  void initState() {
    super.initState();
    context.read<SessionCubit>().restoreSession();
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<SessionCubit, SessionState>(
      builder: (context, state) {
        if (state is SessionAuthenticated) {
          return const HomePage();
        }
        if (state is SessionUnauthenticated) {
          return BlocProvider<LoginCubit>(
            create: (_) => getIt<LoginCubit>(),
            child: const LoginPage(),
          );
        }
        // SessionInitial or SessionLoading: restoreSession is in flight.
        return const Scaffold(body: Center(child: CircularProgressIndicator()));
      },
    );
  }
}
