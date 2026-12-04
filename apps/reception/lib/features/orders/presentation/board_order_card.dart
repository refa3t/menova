import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/delivery_check.dart';
import '../domain/order_board.dart';
import '../domain/order_verification.dart';
import 'order_action_bar.dart';
import 'order_card.dart';
import 'order_providers.dart';
import 'order_timer_badge.dart';
import 'print_ticket_button.dart';

/// One order on the live board: its card with the wait timer, the price and
/// delivery re-checks, and the staff actions. Tapping toggles the details.
class BoardOrderCard extends ConsumerWidget {
  const BoardOrderCard({
    super.key,
    required this.entry,
    required this.now,
    required this.highlight,
    required this.expanded,
    required this.onTap,
  });

  final BoardOrder entry;
  final ValueListenable<DateTime> now;
  final bool highlight;
  final bool expanded;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final order = entry.order;
    final pricing = ref.watch(pricingDataProvider);
    final deliveryKey = deliveryCheckKey(order);
    return GestureDetector(
      onTap: onTap,
      child: OrderCard(
        order: order,
        highlight: highlight,
        expanded: expanded,
        onToggleExpanded: onTap,
        timer: OrderTimerBadge(placedAt: entry.placedAt, now: now),
        verification: pricing == null ? null : verifyOrder(order, pricing),
        deliveryCheck: deliveryKey == null
            ? null
            : ref.watch(deliveryCheckProvider(deliveryKey)).value,
        actions: OrderActionBar(
          order: order,
          trailing: PrintTicketButton(orderId: order.id),
        ),
      ),
    );
  }
}
