import 'package:freezed_annotation/freezed_annotation.dart';

part 'gift_card_response_dto.freezed.dart';
part 'gift_card_response_dto.g.dart';

/// Mirrors the backend's `GiftCardResponse`. Only declares the fields this
/// feature uses (`giftCardCode`, `balance`, `active`, `expirationDate`,
/// `createdAt`) — json_serializable ignores unknown keys, so the backend's
/// other fields (`merchantId`) are simply never read.
@freezed
sealed class GiftCardResponseDto with _$GiftCardResponseDto {
  const factory GiftCardResponseDto({
    required String giftCardCode,
    required double balance,
    required bool active,
    required DateTime expirationDate,
    required DateTime createdAt,
  }) = _GiftCardResponseDto;

  factory GiftCardResponseDto.fromJson(Map<String, dynamic> json) =>
      _$GiftCardResponseDtoFromJson(json);
}
