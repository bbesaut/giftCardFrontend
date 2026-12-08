import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/repositories/gift_card_repository.dart';
import 'gift_cards_state.dart';

class GiftCardsCubit extends Cubit<GiftCardsState> {
  GiftCardsCubit(this._repository) : super(const GiftCardsState.initial());

  final GiftCardRepository _repository;

  /// Loads one page of the caller's own gift cards. [page] is 0-indexed,
  /// matching the backend's convention — the UI converts to/from the
  /// 1-indexed page numbers it displays.
  Future<void> loadPage(int page) async {
    emit(const GiftCardsState.loading());
    final result = await _repository.getMyGiftCards(page: page);
    result.match(
      (failure) => emit(GiftCardsState.failure(failure.message)),
      (page) => emit(GiftCardsState.loaded(page)),
    );
  }
}
