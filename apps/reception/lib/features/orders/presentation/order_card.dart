import 'package:core/core.dart';
import 'package:flutter/material.dart';

import '../../../core/strings/app_strings.dart';
import '../domain/delivery_check.dart';
import '../domain/order_verification.dart';
import 'order_card_header.dart';
import 'order_customer_details.dart';
import 'order_item_details.dart';
import 'order_labels.dart';
import 'order_review_banners.dart';
import 'order_totals.dart';

/// Kitchen order card (P1-F03, FR-OR-03): size and options, kept defaults,
/// added extras, and removed defaults as "بدون X" in a distinct colour, plus
/// notes and pickup or delivery details. Reads only frozen order data.
///
/// On the board it starts compact (header, warnings, item titles, total and
/// actions) and [onToggleExpanded] opens the full details.
class OrderCard extends StatelessWidget {
  const OrderCard({
    super.key,
    required this.order,
    this.highlight = false,
    this.verification,
    this.deliveryCheck,
    this.actions,
    this.timer,
    this.expanded = true,
    this.onToggleExpanded,
  });

  final Order order;

  /// True for a newly arrived order.
  final bool highlight;

  /// Re-pricing result (amended SEC-02); null while prices load.
  final OrderVerification? verification;

  /// Re-measured delivery distance and fee; null for pickup or while it
  /// loads.
  final DeliveryCheck? deliveryCheck;

  /// Status and payment actions (P1-F04, P1-F05).
  final Widget? actions;

  /// Wait-time badge shown in the header; null to hide it.
  final Widget? timer;

  /// Full details when true; the compact view otherwise.
  final bool expanded;

  /// Shows a details toggle when set.
  final VoidCallback? onToggleExpanded;

  BorderSide _border(ColorScheme scheme) {
    if (needsReview(verification, deliveryCheck)) {
      return BorderSide(color: scheme.error, width: 3);
    }
    if (highlight) return BorderSide(color: scheme.primary, width: 3);
    return BorderSide.none;
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: _border(Theme.of(context).colorScheme),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            OrderCardHeader(order: order, timer: timer),
            OrderReviewBanners(
              verification: verification,
              deliveryCheck: deliveryCheck,
            ),
            const SizedBox(height: 4),
            if (expanded) _Details(order: order) else _Summary(order: order),
            if (onToggleExpanded != null)
              _DetailsToggle(expanded: expanded, onPressed: onToggleExpanded!),
            const Divider(height: 24),
            OrderTotals(order: order, breakdown: expanded),
            if (actions != null) ...[const Divider(height: 24), actions!],
          ],
        ),
      ),
    );
  }
}

/// The compact view: the guest's name and the item titles.
class _Summary extends StatelessWidget {
  const _Summary({required this.order});

  final Order order;

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.titleSmall;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(order.customer.name, maxLines: 1, overflow: TextOverflow.ellipsis),
        const Divider(height: 16),
        for (final item in order.items) Text(item.title, style: style),
      ],
    );
  }
}

/// The full view: customer details, every item and the order's notes.
class _Details extends StatelessWidget {
  const _Details({required this.order});

  final Order order;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        OrderCustomerDetails(customer: order.customer),
        const Divider(height: 24),
        for (final item in order.items) OrderItemDetails(item: item),
        if (order.notesLabel case final notes?) ...[
          const SizedBox(height: 8),
          Text(notes, style: const TextStyle(fontWeight: FontWeight.w600)),
        ],
      ],
    );
  }
}

class _DetailsToggle extends StatelessWidget {
  const _DetailsToggle({required this.expanded, required this.onPressed});

  final bool expanded;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: TextButton.icon(
        onPressed: onPressed,
        style: TextButton.styleFrom(minimumSize: const Size(44, 44)),
        icon: Icon(expanded ? Icons.expand_less : Icons.expand_more),
        label: Text(expanded ? AppStrings.hideDetails : AppStrings.showDetails),
      ),
    );
  }
}
