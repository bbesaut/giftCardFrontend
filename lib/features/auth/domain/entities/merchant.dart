import 'package:freezed_annotation/freezed_annotation.dart';

part 'merchant.freezed.dart';

/// Minimal view of the merchant a user belongs to. Mirrors the backend's
/// `CurrentUserResponse.MerchantSummary`.
@freezed
sealed class Merchant with _$Merchant {
  const factory Merchant({required int id, required String name}) = _Merchant;
}
