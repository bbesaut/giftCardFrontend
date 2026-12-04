import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../auth/domain/entities/current_user.dart';
import '../../../auth/presentation/cubit/session_cubit.dart';
import '../../../auth/presentation/cubit/session_state.dart';

/// Compact "who's logged in" display meant for the app bar: an avatar with
/// the merchant (or role) initial, the merchant name, and the email
/// underneath.
class CurrentUserSummary extends StatelessWidget {
  const CurrentUserSummary({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<SessionCubit, SessionState>(
      builder: (context, state) {
        return switch (state) {
          SessionLoading() => const SizedBox(
            height: 20,
            width: 20,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
          SessionAuthenticated(user: final user) => _UserBadge(user: user),
          SessionInitial() ||
          SessionUnauthenticated() => const SizedBox.shrink(),
        };
      },
    );
  }
}

class _UserBadge extends StatelessWidget {
  const _UserBadge({required this.user});

  final CurrentUser user;

  @override
  Widget build(BuildContext context) {
    final foreground = Theme.of(context).appBarTheme.foregroundColor;
    final displayName = user.merchant?.name ?? 'Admin';

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        CircleAvatar(
          radius: 16,
          backgroundColor: foreground?.withValues(alpha: 0.2),
          child: Text(
            displayName[0].toUpperCase(),
            style: TextStyle(color: foreground, fontWeight: FontWeight.bold),
          ),
        ),
        const SizedBox(width: 8),
        Column(
          // = VerticalBox
          mainAxisSize: MainAxisSize.min, // (for a Column) min = the bow will take the minimum height possible, max = the box takes all the parent's height // = width :fit-content or 100% in CSS
          crossAxisAlignment: CrossAxisAlignment.start, // (crossAxis in a Column is X) start = each element will be horizontally at the left of the box
          mainAxisAlignment: MainAxisAlignment.start, // (mainAxis in a Column is Y) start = each element will be vertically at the top of the box
          children: [
            Text(
              displayName,
              style: TextStyle(
                color: foreground,
                fontWeight: FontWeight.bold,
                fontSize: 13,
              ),
            ),
            Text(
              user.email,
              style: TextStyle(
                color: foreground?.withValues(alpha: 0.85),
                fontSize: 11,
              ),
            ),
          ],
        ),
      ],
    );
  }
}
