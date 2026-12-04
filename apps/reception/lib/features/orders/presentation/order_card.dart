import 'package:core/core.dart';
import 'package:flutter/material.dart';

import '../../../core/strings/app_strings.dart';
import '../../../core/theme/app_theme.dart';
import '../domain/delivery_check.dart';
import '../domain/order_verification.dart';
import 'kitchen_marks.dart';
import 'order_card_header.dart';
import 'order_customer_details.dart';
import 'order_item_details.dart';
import 'order_labels.dart';
import 'order_review_banners.dart';
import 'order_totals.dart';

/// Kitchen order card (P1-F03, FR-OR-03, design P0-08): size and options,
/// kept defaults, added extras, and removed defaults as "بدون X" in a
/// distinct red block, plus notes and pickup or delivery details. Reads only
/// frozen order data. The card grows with its content.
///
/// On the board it starts compact (header, warnings, item titles with their
/// extras and "بدون X", total and actions) and [onToggleExpanded] opens the
/// full details.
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

  /// Status, payment and print actions (P1-F04, P1-F05, P1-F06).
  final Widget? actions;

  /// Wait-time badge shown in the header; null to hide it.
  final Widget? timer;

  /// Full details when true; the compact view otherwise.
  final bool expanded;

  /// Shows a details toggle when set.
  final VoidCallback? onToggleExpanded;

  @override
  Widget build(BuildContext context) {
    return _CardFrame(
      flagged: needsReview(verification, deliveryCheck),
      highlight: highlight,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          OrderCardHeader(order: order, timer: timer),
          OrderReviewBanners(
            verification: verification,
            deliveryCheck: deliveryCheck,
          ),
          if (expanded) _Details(order: order) else _Summary(order: order),
          if (onToggleExpanded != null)
            _DetailsToggle(expanded: expanded, onPressed: onToggleExpanded!),
          const SizedBox(height: 4),
          OrderTotals(order: order, breakdown: expanded),
          if (actions != null) ...[const SizedBox(height: 10), actions!],
        ],
      ),
    );
  }
}

/// White card with a thin border; a 3px red border when a re-check failed,
/// or a 3px brand border with a soft glow for a newly arrived order.
class _CardFrame extends StatelessWidget {
  const _CardFrame({
    required this.flagged,
    required this.highlight,
    required this.child,
  });

  final bool flagged;
  final bool highlight;
  final Widget child;

  BorderSide get _side {
    if (flagged) return const BorderSide(color: AppColors.error, width: 3);
    if (highlight) return const BorderSide(color: AppColors.primary, width: 3);
    return const BorderSide(color: AppColors.border);
  }

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(AppRadii.card);
    return DecoratedBox(
      key: ValueKey(
        flagged ? 'card-flagged' : (highlight ? 'card-new' : 'card-plain'),
      ),
      decoration: BoxDecoration(
        borderRadius: radius,
        boxShadow: highlight && !flagged
            ? const [BoxShadow(color: AppColors.newGlow, spreadRadius: 4)]
            : null,
      ),
      child: Material(
        color: AppColors.card,
        shape: RoundedRectangleBorder(borderRadius: radius, side: _side),
        child: Padding(padding: const EdgeInsets.all(12), child: child),
      ),
    );
  }
}

/// The compact view: each item's title, extras and "بدون X", then the
/// guest's name.
class _Summary extends StatelessWidget {
  const _Summary({required this.order});

  final Order order;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final item in order.items) OrderItemSummary(item: item),
        const SizedBox(height: 6),
        Text(
          order.customer.name,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontSize: 13, color: AppColors.textMuted),
        ),
      ],
    );
  }
}

/// The full view: every item, the order's notes and the guest's details.
class _Details extends StatelessWidget {
  const _Details({required this.order});

  final Order order;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final item in order.items) OrderItemDetails(item: item),
        if (order.notesLabel case final notes?) NoteBox(notes),
        OrderCustomerDetails(customer: order.customer),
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
        style: TextButton.styleFrom(minimumSize: minTouch),
        icon: Icon(expanded ? Icons.expand_less : Icons.expand_more),
        label: Text(expanded ? AppStrings.hideDetails : AppStrings.showDetails),
      ),
    );
  }
}
