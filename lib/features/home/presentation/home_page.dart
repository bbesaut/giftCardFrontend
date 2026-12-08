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
import 'widgets/logout_button.dart';
import 'widgets/nav_button.dart';
import 'widgets/nav_destination.dart';
import 'widgets/nav_menu_button.dart';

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

  // Below this width the nav pill buttons would overflow the app bar -
  // collapse them into a single dropdown menu instead, like a mobile
  // hamburger menu.
  static const double _compactBreakpoint = 600;

  @override
  Widget build(BuildContext context) {
    final destinations = [
      NavDestination(
        icon: Icons.home,
        label: 'HOME',
        onPressed: () => setState(() => _section = _HomeSection.welcome),
      ),
      NavDestination(
        icon: Icons.card_giftcard,
        label: 'GIFT CARDS',
        onPressed: () => setState(() => _section = _HomeSection.giftCards),
      ),
    ];
    final isCompact = MediaQuery.sizeOf(context).width < _compactBreakpoint;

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
          // On a narrow screen the pill buttons would overflow, so they
          // collapse into a single hamburger-style menu button pinned to
          // the leading edge instead - putting it in `title` fights the app
          // bar's own centering once the actions take up most of the
          // remaining width. The user badge moves into `title` too (the
          // logout button is all that's left in `actions`), so it gets
          // centered rather than being squeezed to one side.
          leading: isCompact ? NavMenuButton(destinations: destinations) : null,
          centerTitle: true,
          title: isCompact
              ? const CurrentUserSummary()
              : Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (var i = 0; i < destinations.length; i++) ...[
                      if (i > 0) const SizedBox(width: 8),
                      NavButton(destination: destinations[i]),
                    ],
                  ],
                ),
          actions: [
            if (!isCompact) ...[
              const CurrentUserSummary(),
              const SizedBox(width: 12),
            ],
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
