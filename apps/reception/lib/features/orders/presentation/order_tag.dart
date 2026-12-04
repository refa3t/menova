import 'package:core/core.dart';
import 'package:flutter/material.dart';

import '../../../core/strings/app_strings.dart';
import '../../../core/theme/app_theme.dart';

TagColors fulfillmentColors(Fulfillment f) => switch (f) {
  Fulfillment.delivery => TagPalette.delivery,
  Fulfillment.pickup => TagPalette.pickup,
};

IconData fulfillmentIcon(Fulfillment f) => switch (f) {
  Fulfillment.delivery => Icons.delivery_dining,
  Fulfillment.pickup => Icons.storefront,
};

TagColors paymentColors(PaymentStatus s) => switch (s) {
  PaymentStatus.unpaid => TagPalette.unpaid,
  PaymentStatus.paid => TagPalette.paid,
  PaymentStatus.refunded => TagPalette.neutral,
};

/// A small coloured label in the card's header, with an optional icon.
class OrderTag extends StatelessWidget {
  const OrderTag({
    super.key,
    required this.label,
    this.colors = TagPalette.neutral,
    this.icon,
  });

  /// Pickup or delivery, with its icon and colour.
  factory OrderTag.fulfillment(Fulfillment f) => OrderTag(
    label: AppStrings.fulfillment(f),
    colors: fulfillmentColors(f),
    icon: fulfillmentIcon(f),
  );

  factory OrderTag.payment(PaymentStatus s) =>
      OrderTag(label: AppStrings.paymentStatus(s), colors: paymentColors(s));

  factory OrderTag.status(OrderStatus s) =>
      OrderTag(label: AppStrings.orderStatus(s));

  final String label;
  final TagColors colors;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final style = TextStyle(
      color: colors.foreground,
      fontSize: 12,
      fontWeight: FontWeight.w700,
    );
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: colors.background,
        borderRadius: BorderRadius.circular(AppRadii.tag),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon case final i?) ...[
            Icon(i, size: 14, color: colors.foreground),
            const SizedBox(width: 4),
          ],
          Text(label, style: style),
        ],
      ),
    );
  }
}
