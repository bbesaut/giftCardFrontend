import 'package:flutter/material.dart';

import '../../domain/entities/gift_card.dart';

/// One gift card in the list: its amount, code (masked, revealed on
/// demand), active/inactive status and expiration date.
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
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              'Code:',
                              style: Theme.of(context).textTheme.bodySmall
                                  ?.copyWith(color: Colors.grey.shade400),
                            ),
                            _GiftCardCode(code: giftCard.code),
                          ],
                        ),
                      ),
                      Expanded(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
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
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            _StatusBadge(active: giftCard.active),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Text(
                                  'Expiration date',
                                  style: Theme.of(context).textTheme.bodySmall
                                      ?.copyWith(color: Colors.grey.shade600),
                                ),
                                Text(_formatDateUS(giftCard.expirationDate)),
                              ],
                            ),
                          ],
                        ),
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

/// The card's code, masked by default (only its first characters shown) with
/// a "Show"/"Hide" toggle to reveal it in full. Masked like a credit card
/// number rather than shown plainly, since a gift card code is sensitive
/// (whoever has it can spend the card) and most of the time nobody needs to
/// read the whole thing at a glance.
class _GiftCardCode extends StatefulWidget {
  const _GiftCardCode({required this.code});

  final String code;

  @override
  State<_GiftCardCode> createState() => _GiftCardCodeState();
}

class _GiftCardCodeState extends State<_GiftCardCode> {
  bool _revealed = false;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          _revealed ? widget.code : _maskCode(widget.code),
          overflow: TextOverflow.ellipsis,
          style: Theme.of(context).textTheme.bodySmall
              ?.copyWith(fontFamily: 'monospace'),
        ),
        OutlinedButton.icon(
          onPressed: () => setState(() => _revealed = !_revealed),
          icon: Icon(
            _revealed ? Icons.visibility_off : Icons.visibility,
            size: 16,
          ),
          label: Text(_revealed ? 'Hide' : 'Show'),
          style: OutlinedButton.styleFrom(
            foregroundColor: Colors.grey.shade700,
            side: BorderSide(color: Colors.grey.shade400),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(4),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 8),
            minimumSize: const Size(0, 0),
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            alignment: Alignment.centerLeft,
          ),
        ),
      ],
    );
  }
}

const int _visibleCodePrefixLength = 6;

String _maskCode(String code) {
  if (code.length <= _visibleCodePrefixLength) return code;
  return '${code.substring(0, _visibleCodePrefixLength)}••••••';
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

String _formatDateUS(DateTime date) {
  final month = date.month.toString().padLeft(2, '0');
  final day = date.day.toString().padLeft(2, '0');
  return '$month/$day/${date.year}';
}
