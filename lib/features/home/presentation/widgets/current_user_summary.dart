import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../auth/presentation/cubit/session_cubit.dart';
import '../../../auth/presentation/cubit/session_state.dart';

class CurrentUserSummary extends StatelessWidget {
  const CurrentUserSummary({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<SessionCubit, SessionState>(
      builder: (context, state) {
        return switch (state) {
          SessionLoading() => const CircularProgressIndicator(),
          SessionAuthenticated(user: final user) => Text(
            user.merchant == null
                ? user.email
                : '${user.email} — ${user.merchant!.name}',
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          SessionInitial() ||
          SessionUnauthenticated() => const SizedBox.shrink(),
        };
      },
    );
  }
}
