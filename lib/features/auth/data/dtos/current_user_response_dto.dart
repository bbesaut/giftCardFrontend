import 'package:freezed_annotation/freezed_annotation.dart';

import 'merchant_summary_dto.dart';

part 'current_user_response_dto.freezed.dart';
part 'current_user_response_dto.g.dart';

/// Mirrors the backend's `CurrentUserResponse`: `GET /api/v1/auth/me`.
/// `role` stays a raw `String` here (the repository maps it to [UserRole])
/// so this DTO matches the wire format exactly, same as every other DTO.
@freezed
sealed class CurrentUserResponseDto with _$CurrentUserResponseDto {
  const factory CurrentUserResponseDto({
    required int userId,
    required String email,
    required String role,
    required bool owner,
    MerchantSummaryDto? merchant,
  }) = _CurrentUserResponseDto;

  factory CurrentUserResponseDto.fromJson(Map<String, dynamic> json) =>
      _$CurrentUserResponseDtoFromJson(json);
}
