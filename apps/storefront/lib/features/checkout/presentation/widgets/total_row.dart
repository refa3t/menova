import 'package:flutter/material.dart';

import '../../../../core/strings/app_strings.dart';

/// One line of the checkout totals; an unknown [amount] shows as "—".
class TotalRow extends StatelessWidget {
  const TotalRow(
    this.label,
    this.amount, {
    super.key,
    this.strong = false,
    this.minus = false,
  });

  final String label;
  final int? amount;
  final bool strong;

  /// Taken off the total (a discount).
  final bool minus;

  @override
  Widget build(BuildContext context) {
    final style = strong
        ? Theme.of(context).textTheme.titleMedium
        : Theme.of(context).textTheme.bodyMedium;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: [
          Expanded(child: Text(label, style: style)),
          const SizedBox(width: 8),
          Text(
            amount == null
                ? '—'
                : '${minus ? '− ' : ''}${AppStrings.price(amount!)}',
            style: style,
          ),
        ],
      ),
    );
  }
}
