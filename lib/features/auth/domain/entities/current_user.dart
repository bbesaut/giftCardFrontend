import 'package:freezed_annotation/freezed_annotation.dart';

import 'merchant.dart';
import 'user_role.dart';

part 'current_user.freezed.dart';

/// Profile of the authenticated user, as returned by `GET /me`. Lets the
/// front bootstrap "who is logged in" after a login or a page reload.
///
/// `merchant` is null for an [UserRole.admin], who has no merchant of their
/// own (mirrors the backend's `CurrentUserResponse`).
@freezed
sealed class CurrentUser with _$CurrentUser {
  const factory CurrentUser({
    required int userId,
    required String email,
    required UserRole role,
    required bool owner,
    Merchant? merchant,
  }) = _CurrentUser;
}
