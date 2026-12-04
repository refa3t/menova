import 'package:core/core.dart';
import 'package:flutter/material.dart';

import '../../../core/strings/app_strings.dart';
import '../../../core/theme/app_theme.dart';
import 'order_labels.dart';

/// The order's total in bold under a rule, preceded by the subtotal,
/// discount and delivery fee when [breakdown] is on and the order has a
/// discount or a fee.
class OrderTotals extends StatelessWidget {
  const OrderTotals({super.key, required this.order, this.breakdown = true});

  final Order order;
  final bool breakdown;

  @override
  Widget build(BuildContext context) {
    final showBreakdown = breakdown && order.hasBreakdown;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (showBreakdown) ...[
          _Amount(AppStrings.subtotal, order.itemsTotal),
          if (order.discountLabel case final label?)
            _Amount(label, order.discount, minus: true),
          if (order.deliveryFee > 0)
            _Amount(AppStrings.deliveryFee, order.deliveryFee),
        ],
        Container(
          margin: const EdgeInsets.only(top: 6),
          padding: const EdgeInsets.only(top: 8),
          decoration: const BoxDecoration(
            border: Border(top: BorderSide(color: AppColors.border)),
          ),
          child: DefaultTextStyle.merge(
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
            child: Row(
              children: [
                const Text(AppStrings.total),
                const Spacer(),
                Text(AppStrings.price(order.total)),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _Amount extends StatelessWidget {
  const _Amount(this.label, this.amount, {this.minus = false});

  final String label;
  final int amount;

  /// Taken off the total (a discount).
  final bool minus;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: [
          Expanded(child: Text(label)),
          const SizedBox(width: 8),
          Text('${minus ? '− ' : ''}${AppStrings.price(amount)}'),
        ],
      ),
    );
  }
}
