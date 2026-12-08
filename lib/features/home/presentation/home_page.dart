import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/di/service_locator.dart';
import '../../auth/presentation/cubit/login_cubit.dart';
import '../../auth/presentation/cubit/session_cubit.dart';
import '../../auth/presentation/cubit/session_state.dart';
import '../../auth/presentation/pages/login_page.dart';
import '../../gift_cards/presentation/cubit/gift_cards_cubit.dart';
import '../../gift_cards/presentation/pages/gift_cards_page.dart';
import 'widgets/current_user_summary.dart';
import 'widgets/gift_cards_nav_button.dart';
import 'widgets/home_nav_button.dart';
import 'widgets/logout_button.dart';

/// Which section HomePage currently shows below its app bar. The app bar
/// itself (title, nav buttons, user badge, logout) never changes - only
/// this swaps, like a classic website that keeps its top nav while the
/// page content underneath changes. Deliberately not `Navigator.push`:
/// that would replace the whole screen - app bar included - with
/// GiftCardsPage's own.
enum _HomeSection { welcome, giftCards }

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  _HomeSection _section = _HomeSection.welcome;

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
          // Nav buttons (Home, Gift Cards, and future ones) sit together,
          // centered in the app bar, where a title would normally go.
          centerTitle: true,
          title: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              HomeNavButton(
                onPressed: () =>
                    setState(() => _section = _HomeSection.welcome),
              ),
              const SizedBox(width: 8),
              GiftCardsNavButton(
                onPressed: () =>
                    setState(() => _section = _HomeSection.giftCards),
              ),
            ],
          ),
          actions: [
            const CurrentUserSummary(),
            const SizedBox(width: 12),
            const LogoutButton(),
            const SizedBox(width: 8),
          ],
        ),
        // Scaffold does not pad its body away from system UI on its own -
        // without this, the bottom of the content (e.g. the pagination
        // buttons) ends up underneath Android's gesture bar / nav buttons.
        body: SafeArea(
          child: switch (_section) {
            _HomeSection.welcome => const Center(child: Text('Welcome back!')),
            // A fresh GiftCardsCubit per visit, same as before: reopening
            // the section starts back at page 0 rather than keeping stale
            // state.
            _HomeSection.giftCards => BlocProvider<GiftCardsCubit>(
              create: (_) => getIt<GiftCardsCubit>(),
              child: const GiftCardsPage(),
            ),
          },
        ),
      ),
    );
  }
}
