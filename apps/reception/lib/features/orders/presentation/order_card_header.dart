import 'package:core/core.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/strings/app_strings.dart';

/// The card's top: reference, wait timer, print button, and chips for the
/// order status, the payment status and the fulfillment.
class OrderCardHeader extends StatelessWidget {
  const OrderCardHeader({super.key, required this.order, this.timer});

  final Order order;

  /// Wait-time badge; null to hide it.
  final Widget? timer;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Text(
              AppStrings.reference(order.id),
              textDirection: TextDirection.ltr,
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const Spacer(),
            ?timer,
            IconButton(
              tooltip: AppStrings.print,
              onPressed: () => context.push('/ticket/${order.id}'),
              icon: const Icon(Icons.print_outlined),
            ),
          ],
        ),
        Wrap(
          spacing: 6,
          runSpacing: 4,
          children: [
            _Chip(AppStrings.orderStatus(order.status)),
            _Chip(AppStrings.paymentStatus(order.paymentStatus)),
            _Chip(AppStrings.fulfillment(order.customer.fulfillment)),
          ],
        ),
      ],
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: theme.colorScheme.secondaryContainer,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(label, style: theme.textTheme.labelMedium),
    );
  }
}
