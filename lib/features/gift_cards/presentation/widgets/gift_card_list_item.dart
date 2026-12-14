import 'package:flutter/material.dart';

import '../../domain/entities/gift_card.dart';

/// One gift card in the list: its amount, active/inactive status, and
/// expiration/creation dates.
class GiftCardListItem extends StatelessWidget {
  const GiftCardListItem({super.key, required this.giftCard});

  final GiftCard giftCard;

  @override
  Widget build(BuildContext context) {
    // = the element of the list
    final borderColor = Colors.grey.shade300;
    return Card(
      key: ValueKey(giftCard.code),
      margin: const EdgeInsets.only(bottom: 8),
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(6),
        side: BorderSide.none,
      ),
      clipBehavior: Clip.antiAlias,
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(6),
          border: Border(
            top: BorderSide(color: borderColor, width: 1),
            left: BorderSide(color: borderColor, width: 1),
            bottom: BorderSide(color: borderColor, width: 2),
            right: BorderSide(color: borderColor, width: 2),
          ),
        ),
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                width: 28,
                color: borderColor,
                child: const Center(
                  child: Icon(
                    Icons.card_giftcard,
                    size: 20,
                    color: Colors.grey,
                  ),
                ),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(
                        // Takes all the width the right column (sized to
                        // its own content) doesn't need.
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            Text(
                              'Balance:',
                              style: Theme.of(context).textTheme.bodySmall
                                  ?.copyWith(color: Colors.grey.shade400),
                            ),
                            Text(
                              '${giftCard.amount.toStringAsFixed(2)} \$',
                              style: Theme.of(context).textTheme.headlineSmall,
                            ),
                          ],
                        ),
                      ),
                      // No Expanded: sized to fit its own content (the
                      // status badge and the dates below it) rather than a
                      // fixed share of the card's width.
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          _StatusBadge(active: giftCard.active),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              _DateInfo(
                                label: 'Expiration date',
                                date: giftCard.expirationDate,
                              ),
                              const SizedBox(height: 6),
                              _DateInfo(
                                label: 'Created at',
                                date: giftCard.createdAt,
                              ),
                            ],
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatusBadge extends StatelessWidget {
  // Widget for "Active" or "Inactive"
  const _StatusBadge({required this.active});

  final bool active;

  @override
  Widget build(BuildContext context) {
    final color = active ? Colors.green : Colors.red;
    return Chip(
      label: Text(active ? 'Active' : 'Inactive'),
      backgroundColor: color.withValues(alpha: 0.15),
      labelStyle: TextStyle(color: color.shade800),
      side: BorderSide.none,
    );
  }
}

/// A small, muted "label above value" date display - used for both the
/// expiration and creation dates, which are secondary info compared to the
/// balance and status.
class _DateInfo extends StatelessWidget {
  const _DateInfo({required this.label, required this.date});

  final String label;
  final DateTime date;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Text(
          label,
          style: Theme.of(context).textTheme.labelSmall
              ?.copyWith(color: Colors.grey.shade500),
        ),
        Text(
          _formatDate(date),
          style: Theme.of(context).textTheme.labelSmall
              ?.copyWith(color: Colors.grey.shade600),
        ),
      ],
    );
  }
}

String _formatDate(DateTime date) {
  final day = date.day.toString().padLeft(2, '0');
  final month = date.month.toString().padLeft(2, '0');
  return '$day.$month.${date.year}';
}
