import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/entities/gift_card_page.dart';
import '../cubit/gift_cards_cubit.dart';
import '../cubit/gift_cards_state.dart';
import '../widgets/gift_card_list_item.dart';
import '../widgets/pagination_controls.dart';

class GiftCardsPage extends StatefulWidget {
  // parent
  const GiftCardsPage({super.key});

  static const String title = 'MY GIFT CARDS';

  @override
  State<GiftCardsPage> createState() => _GiftCardsPageState();
}

class _GiftCardsPageState extends State<GiftCardsPage> {
  /// Tracked here, not in `GiftCardsState`, so a failed load can be retried
  /// on the page the user was actually on instead of resetting to page 0.
  int _page = 0; // reason of why we need a StatefulWidget

  @override
  void initState() {
    super.initState();
    context.read<GiftCardsCubit>().loadPage(_page);
  }

  void _goToPage(int page) {
    setState(() => _page = page);
    context.read<GiftCardsCubit>().loadPage(page);
  }

  @override
  Widget build(BuildContext context) {
    // No Scaffold/AppBar of its own anymore: this widget is embedded as the
    // body of HomePage's Scaffold, which keeps its own app bar (nav button,
    // user badge, logout) always visible - navigating here must not hide it
    // behind a different screen. The page title is shown as a plain heading
    // instead of an AppBar title, so the user still sees which section
    // they're on.
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Center(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.card_giftcard,
                  color: Theme.of(context).colorScheme.secondary,
                ),
                const SizedBox(width: 8),
                Text(
                  GiftCardsPage.title,
                  style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: Theme.of(context).colorScheme.secondary,
                  ),
                ),
              ],
            ),
          ),
        ),
        const Divider(color: Colors.grey, thickness: 1, height: 33),
        Expanded(
          child: BlocBuilder<GiftCardsCubit, GiftCardsState>(
            builder: (context, state) {
              return switch (state) {
                GiftCardsInitial() || GiftCardsLoading() => const Center(
                  child: CircularProgressIndicator(),
                ),
                GiftCardsLoaded(page: final page) => _GiftCardsList(
                  page: page,
                  onPageSelected:
                      _goToPage, // gives to the child the _goToPage function
                ),
                GiftCardsFailure(message: final message) => _GiftCardsError(
                  message: message,
                  onRetry: () => _goToPage(_page), // supposed to be connected to a retry button, and if we don't write "() =>" here, it will execute _goToPage() directly when _GiftCardsError is built, not when the user clicks retry
                ),
              };
            },
          ),
        ),
      ],
    );
  }
}

class _GiftCardsList extends StatelessWidget {
  // _ = private class
  const _GiftCardsList({required this.page, required this.onPageSelected});

  final GiftCardPage page;
  final ValueChanged<int>
  onPageSelected; // = a function that takes an int in param (comes from parent)

  @override
  Widget build(BuildContext context) {
    if (page.items.isEmpty) {
      return const Center(child: Text('No gift cards yet.'));
    }
    // Mobile-first: the Column below is full width on narrow screens (where
    // the available width is already under maxWidth) and gets capped and
    // centered on wider ones, instead of cards stretching edge to edge.
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 600),
        child: Column(
          children: [
            Expanded(
              // child 1 (= Box that takes all the place available in the parent)
              child: ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: page.items.length,
                itemBuilder:
                    (context, index) => // elem of the list =
                        GiftCardListItem(giftCard: page.items[index]), // GiftCardListItem = widget, and we give him the giftcards infos in the constructor
              ),
            ),
            PaginationControls(
              // child 2
              currentPage: page.page,
              totalPages: page.totalPages,
              hasPrevious: page.hasPrevious,
              hasNext: page.hasNext,
              onPageSelected: onPageSelected,
            ),
          ],
        ),
      ),
    );
  }
}

class _GiftCardsError extends StatelessWidget {
  const _GiftCardsError({required this.message, required this.onRetry});

  final String message;
  final VoidCallback
  onRetry; // expecting a funciton given by the parent when declared

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(message, textAlign: TextAlign.center),
            const SizedBox(height: 12),
            ElevatedButton(onPressed: onRetry, child: const Text('Retry')),
          ],
        ),
      ),
    );
  }
}
