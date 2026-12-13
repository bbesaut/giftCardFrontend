import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/theme/app_theme.dart';
import '../../domain/entities/gift_card_filter.dart';
import '../../domain/entities/gift_card_page.dart';
import '../cubit/gift_cards_cubit.dart';
import '../cubit/gift_cards_state.dart';
import '../widgets/gift_card_date_filter.dart';
import '../widgets/gift_card_list_item.dart';
import '../widgets/gift_card_status_filter.dart';
import '../widgets/gift_cards_search_bar.dart';
import '../widgets/pagination_controls.dart';
import '../widgets/results_count.dart';

class GiftCardsPage extends StatefulWidget {
  // parent
  const GiftCardsPage({super.key});

  static const String title = 'MY GIFT CARDS';

  /// Mobile-first: content is full width on narrow screens (where the
  /// available width is already under this) and gets capped and centered on
  /// wider ones, instead of cards stretching edge to edge.
  static const double maxContentWidth = 600;

  @override
  State<GiftCardsPage> createState() => _GiftCardsPageState();
}

/// Stateful only to trigger the first load once, when the page opens. The
/// current page and filter live in [GiftCardsCubit], the single source of
/// truth.
class _GiftCardsPageState extends State<GiftCardsPage> {
  @override
  void initState() {
    super.initState();
    context.read<GiftCardsCubit>().loadPage(0);
  }

  @override
  Widget build(BuildContext context) {
    // No Scaffold/AppBar of its own anymore: this widget is embedded as the
    // body of HomePage's Scaffold, which keeps its own app bar (nav button,
    // user badge, logout) always visible - navigating here must not hide it
    // behind a different screen. The page title is shown as a plain heading
    // instead of an AppBar title, so the user still sees which section
    // they're on.
    //
    // The transparent Material is a safety net: the text field and the
    // buttons need a Material ancestor, which the page must not assume its
    // host provides.
    return Material(
      type: MaterialType.transparency,
      child: Column(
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
                  Flexible(
                    child: Text(
                      GiftCardsPage.title,
                      style: Theme.of(context).textTheme.headlineMedium
                          ?.copyWith(
                            fontWeight: FontWeight.bold,
                            color: Theme.of(context).colorScheme.secondary,
                          ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const Divider(color: Colors.grey, thickness: 1, height: 33),
          Expanded(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  maxWidth: GiftCardsPage.maxContentWidth,
                ),
                child: const Column(
                  children: [
                    // Siblings, not children, of the BlocBuilder below: the
                    // spinner replaces only the results, so the search field
                    // is never rebuilt from scratch and keeps its focus.
                    _GiftCardsFilters(),
                    Expanded(child: _GiftCardsResults()),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _GiftCardsFilters extends StatefulWidget {
  const _GiftCardsFilters();

  @override
  State<_GiftCardsFilters> createState() => _GiftCardsFiltersState();
}

/// Stateful only to own a UI-level reset counter for the typed fields.
class _GiftCardsFiltersState extends State<_GiftCardsFilters> {
  /// Bumped on every "Clear" and used in the [ValueKey] of the search bar and
  /// of the date filter (prefixed, siblings can't share a key): a new key rebuilds them with the cubit's (cleared)
  /// values. An explicit signal is needed because text typed but never applied
  /// (search text still in the debounce, an incomplete date) never reaches the
  /// cubit, so no prop changes and the fields could not infer the reset.
  /// Chosen over page-owned controllers to keep the widgets' APIs unchanged;
  /// the cubit API is untouched too.
  int _resetCount = 0;

  void _clearFilters(GiftCardsCubit cubit) {
    cubit.clearFilters();
    setState(() => _resetCount++);
  }

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<GiftCardsCubit>();
    return BlocSelector<GiftCardsCubit, GiftCardsState, GiftCardFilter>(
      selector: (state) => state.currentFilter,
      builder: (context, filter) {
        return Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              GiftCardsSearchBar(
                key: ValueKey('search-$_resetCount'),
                code: filter.code ?? '',
                onChanged: cubit.setCode,
              ),
              const SizedBox(height: 8),
              GiftCardDateFilter(
                key: ValueKey('dates-$_resetCount'),
                createdAfter: filter.createdAfter,
                createdBefore: filter.createdBefore,
                onChanged: cubit.setDateRange,
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  GiftCardStatusFilter(
                    active: filter.active,
                    onChanged: cubit.setActive,
                  ),
                  TextButton.icon(
                    style: TextButton.styleFrom(
                      shape: AppTheme.filterControlShape,
                    ),
                    onPressed: filter.isEmpty
                        ? null
                        : () => _clearFilters(cubit),
                    icon: const Icon(Icons.filter_alt_off),
                    label: const Text('Clear'),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}

class _GiftCardsResults extends StatelessWidget {
  const _GiftCardsResults();

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<GiftCardsCubit>();
    return BlocBuilder<GiftCardsCubit, GiftCardsState>(
      builder: (context, state) {
        return switch (state) {
          GiftCardsInitial() || GiftCardsLoading() => const Center(
            child: CircularProgressIndicator(),
          ),
          GiftCardsLoaded(page: final page, filter: final filter) =>
            _GiftCardsList(
              page: page,
              filtered: !filter.isEmpty,
              onPageSelected: cubit.loadPage, // gives to the child the function
            ),
          GiftCardsFailure(message: final message) => _GiftCardsError(
            message: message,
            // "() =>" so retry runs on tap, not when _GiftCardsError is built.
            onRetry: () => cubit.retry(),
          ),
        };
      },
    );
  }
}

class _GiftCardsList extends StatelessWidget {
  // _ = private class
  const _GiftCardsList({
    required this.page,
    required this.filtered,
    required this.onPageSelected,
  });

  final GiftCardPage page;

  /// Whether the page is the result of a non-empty filter: only changes the
  /// wording ("found", "match your filters"), the data is already filtered.
  final bool filtered;
  final ValueChanged<int>
  onPageSelected; // = a function that takes an int in param (comes from parent)

  @override
  Widget build(BuildContext context) {
    if (page.items.isEmpty) {
      if (!filtered) {
        return const Center(child: Text('No gift cards yet.'));
      }
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('No gift cards match your filters.'),
            const SizedBox(height: 8),
            ResultsCount(totalElements: page.totalElements, filtered: true),
          ],
        ),
      );
    }
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Align(
            alignment: Alignment.centerLeft,
            child: ResultsCount(
              totalElements: page.totalElements,
              filtered: filtered,
            ),
          ),
        ),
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
