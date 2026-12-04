import 'package:core/core.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/strings/app_strings.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/panel_card.dart';
import 'widgets/order_header.dart';
import 'widgets/order_steps.dart';
import 'widgets/ordered_items_card.dart';
import 'widgets/status_cards.dart';

/// Order confirmation and tracking (P1-E09, P0-08 c): the reference number,
/// order and payment statuses shown separately (CLAUDE.md 5.3), the live
/// steps, where it goes and what was ordered, from the frozen snapshot.
class OrderStatusView extends StatelessWidget {
  const OrderStatusView({super.key, required this.order});

  final Order order;

  @override
  Widget build(BuildContext context) {
    final cancelled = order.status == OrderStatus.cancelled;
    final customer = order.customer;
    final delivery = customer.fulfillment == Fulfillment.delivery;
    final width = MediaQuery.sizeOf(context).width;
    final gutter = AppLayout.gutter(width);
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: AppLayout.readingWidth),
        child: ListView(
          padding: EdgeInsets.fromLTRB(gutter, 12, gutter, 24),
          children: [
            OrderHeader(orderId: order.id, cancelled: cancelled),
            const SizedBox(height: 12),
            StatusCards(order: order),
            const SizedBox(height: 12),
            if (cancelled)
              PanelCard(
                borderColor: AppColors.error,
                child: Text(
                  AppStrings.orderCancelled,
                  style: const TextStyle(
                    color: AppColors.error,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              )
            else
              PanelCard(
                padding: const EdgeInsets.fromLTRB(6, 14, 6, 12),
                child: Column(
                  children: [
                    OrderSteps(order: order),
                    const SizedBox(height: 8),
                    Text(
                      AppStrings.liveUpdates,
                      textAlign: TextAlign.center,
                      style: AppText.muted.copyWith(fontSize: 12),
                    ),
                  ],
                ),
              ),
            const SizedBox(height: 12),
            PanelCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        delivery
                            ? Icons.delivery_dining_outlined
                            : Icons.storefront_outlined,
                        size: 20,
                        color: AppColors.primary,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          delivery
                              ? AppStrings.deliveryTo
                              : AppStrings.pickupFromRestaurant,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                    ],
                  ),
                  if (delivery && customer.address != null)
                    Text(
                      [
                        customer.address!,
                        if (customer.distanceMeters case final m?)
                          AppStrings.deliveryDistance(m),
                      ].join(' · '),
                      style: const TextStyle(color: AppColors.textMuted),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            OrderedItemsCard(order: order),
            const SizedBox(height: 12),
            OutlinedButton(
              onPressed: () => context.go('/'),
              style: OutlinedButton.styleFrom(
                minimumSize: const Size.fromHeight(52),
                backgroundColor: AppColors.card,
                foregroundColor: AppColors.text,
              ),
              child: Text(AppStrings.backToMenu),
            ),
          ],
        ),
      ),
    );
  }
}
