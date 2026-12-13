import 'package:freezed_annotation/freezed_annotation.dart';

import 'gift_card_response_dto.dart';

part 'gift_card_page_dto.freezed.dart';
part 'gift_card_page_dto.g.dart';

/// Mirrors the backend's `PagedResponse<GiftCardResponse>`. Scoped to this
/// one usage rather than a generic `PagedResponseDto<T>`: a generic
/// json_serializable class needs `genericArgumentFactories` plus a
/// `fromJsonT` callback at every call site, which is more machinery than a
/// single concrete DTO here. Only `content`/`page`/`totalPages`/
/// `totalElements` are kept — `size` is on the wire but nothing in this
/// feature reads it.
@freezed
sealed class GiftCardPageDto with _$GiftCardPageDto {
  const factory GiftCardPageDto({
    required List<GiftCardResponseDto> content,
    required int page,
    required int totalPages,
    required int totalElements,
  }) = _GiftCardPageDto;

  factory GiftCardPageDto.fromJson(Map<String, dynamic> json) =>
      _$GiftCardPageDtoFromJson(json);
}
