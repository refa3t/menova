import 'package:core/core.dart';
import 'package:flutter/material.dart';

import '../../../core/strings/app_strings.dart';
import 'order_tag.dart';

/// The card's top (P0-08): the reference in large digits, tags for pickup
/// or delivery, the payment and the order status, and the wait timer at the
/// end.
class OrderCardHeader extends StatelessWidget {
  const OrderCardHeader({super.key, required this.order, this.timer});

  final Order order;

  /// Wait-time badge; null to hide it.
  final Widget? timer;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Wrap(
            spacing: 6,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                AppStrings.reference(order.id),
                textDirection: TextDirection.ltr,
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  height: 1.1,
                ),
              ),
              OrderTag.fulfillment(order.customer.fulfillment),
              OrderTag.payment(order.paymentStatus),
              OrderTag.status(order.status),
            ],
          ),
        ),
        if (timer != null) ...[const SizedBox(width: 8), timer!],
      ],
    );
  }
}
