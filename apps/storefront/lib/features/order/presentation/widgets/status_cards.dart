import 'package:core/core.dart';
import 'package:flutter/material.dart';

import '../../../../core/strings/app_strings.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/panel_card.dart';

/// Order status and payment as two separate cards (CLAUDE.md 5.3).
class StatusCards extends StatelessWidget {
  const StatusCards({super.key, required this.order});

  final Order order;

  @override
  Widget build(BuildContext context) {
    final cancelled = order.status == OrderStatus.cancelled;
    final payColor = switch (order.paymentStatus) {
      PaymentStatus.paid => AppColors.done,
      PaymentStatus.refunded => AppColors.textMuted,
      PaymentStatus.unpaid => AppColors.text,
    };
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: _StatusCard(
              label: AppStrings.orderStatusLabel,
              value: AppStrings.orderStatus(order.status),
              color: cancelled ? AppColors.error : AppColors.primary,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: _StatusCard(
              label: AppStrings.paymentStatusLabel,
              value: AppStrings.paymentStatus(order.paymentStatus),
              color: payColor,
              note: order.customer.fulfillment == Fulfillment.delivery
                  ? AppStrings.cashOnDelivery
                  : AppStrings.cashAtPickup,
            ),
          ),
        ],
      ),
    );
  }
}

class _StatusCard extends StatelessWidget {
  const _StatusCard({
    required this.label,
    required this.value,
    required this.color,
    this.note,
  });

  final String label;
  final String value;
  final Color color;
  final String? note;

  @override
  Widget build(BuildContext context) {
    return PanelCard(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: AppText.muted),
          const SizedBox(height: 2),
          Text(
            value,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
          if (note != null) Text(note!, style: AppText.muted),
        ],
      ),
    );
  }
}
