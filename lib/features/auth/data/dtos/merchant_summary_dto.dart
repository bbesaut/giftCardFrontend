import 'package:freezed_annotation/freezed_annotation.dart';

part 'merchant_summary_dto.freezed.dart';
part 'merchant_summary_dto.g.dart';

/// Mirrors the backend's `CurrentUserResponse.MerchantSummary`.
@freezed
sealed class MerchantSummaryDto with _$MerchantSummaryDto {
  const factory MerchantSummaryDto({required int id, required String name}) =
      _MerchantSummaryDto;

  factory MerchantSummaryDto.fromJson(Map<String, dynamic> json) =>
      _$MerchantSummaryDtoFromJson(json);
}
