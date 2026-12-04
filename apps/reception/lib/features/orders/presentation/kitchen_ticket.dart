import 'package:core/core.dart';
import 'package:flutter/material.dart';

import '../../../core/strings/app_strings.dart';
import 'dashed_rule.dart';
import 'order_labels.dart';

/// Kitchen ticket (P1-F06, design P0-08): black on white, sized for an 80mm
/// thermal roll, built only from the order's frozen data. The reference is
/// large, pickup or delivery is an inverted band, "بدون X" lines are bold in
/// a thick box with a ✕ mark, notes sit in a dashed box, the totals are
/// itemised and the payment line is boxed. Ends with the developer credit
/// (P1-A07).
class KitchenTicket extends StatelessWidget {
  const KitchenTicket({super.key, required this.order});

  final Order order;

  /// 80mm roll ≈ 302 logical px at 96 dpi.
  static const width = 302.0;

  static const _ink = Colors.black;
  static const _base = TextStyle(color: _ink, fontSize: 13, height: 1.35);
  static const _bold = TextStyle(fontWeight: FontWeight.w800);

  @override
  Widget build(BuildContext context) {
    final created = DateTime.tryParse(order.createdAt)?.toLocal();
    return Container(
      width: width,
      color: Colors.white,
      padding: const EdgeInsets.all(10),
      child: DefaultTextStyle(
        style: _base,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              AppStrings.reference(order.id),
              textAlign: TextAlign.center,
              textDirection: TextDirection.ltr,
              style: const TextStyle(
                fontSize: 30,
                fontWeight: FontWeight.w800,
                height: 1.1,
              ),
            ),
            if (created != null)
              Text(
                AppStrings.stamp(created),
                textAlign: TextAlign.center,
                textDirection: TextDirection.ltr,
              ),
            _Band(AppStrings.fulfillment(order.customer.fulfillment)),
            const _Rule(),
            for (final item in order.items) _TicketItem(item),
            if (order.notesLabel case final notes?) _DashedBox(notes),
            const _Rule(),
            _Customer(order.customer),
            const _Rule(),
            _Totals(order),
            _Boxed(order.paymentLine),
            const _Rule(),
            Text(
              AppStrings.credit,
              textAlign: TextAlign.center,
              style: _base.copyWith(fontSize: 9),
            ),
          ],
        ),
      ),
    );
  }
}

/// Pickup or delivery, white on a black band, readable from the pass.
class _Band extends StatelessWidget {
  const _Band(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 4),
      padding: const EdgeInsets.symmetric(vertical: 3),
      color: KitchenTicket._ink,
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 18,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}

class _Rule extends StatelessWidget {
  const _Rule();

  @override
  Widget build(BuildContext context) => const Padding(
    padding: EdgeInsets.symmetric(vertical: 7),
    child: DashedRule(color: KitchenTicket._ink, thickness: 1.5),
  );
}

class _TicketItem extends StatelessWidget {
  const _TicketItem(this.item);

  final OrderItem item;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(item.title, style: KitchenTicket._bold.copyWith(fontSize: 16)),
          if (item.choices.isNotEmpty) Text(item.choices),
          for (final e in item.extras.entries)
            Text(item.extraLabel(e.key, e.value), style: KitchenTicket._bold),
          for (final id in item.removed) _Without(item.withoutLabel(id)),
          if (item.notesLabel case final notes?) _DashedBox(notes),
        ],
      ),
    );
  }
}

/// "✕ بدون X" in a thick black box.
class _Without extends StatelessWidget {
  const _Without(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    const style = TextStyle(fontSize: 16, fontWeight: FontWeight.w800);
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 3),
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
      decoration: BoxDecoration(
        border: Border.all(color: KitchenTicket._ink, width: 2.5),
      ),
      child: Row(
        children: [
          const Icon(Icons.close, size: 18, color: KitchenTicket._ink),
          const SizedBox(width: 4),
          Expanded(child: Text(label, style: style)),
        ],
      ),
    );
  }
}

/// A note in a dashed box.
class _DashedBox extends StatelessWidget {
  const _DashedBox(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    const rule = DashedRule(color: KitchenTicket._ink, thickness: 1.5);
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          rule,
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
            child: Text(
              text,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
          rule,
        ],
      ),
    );
  }
}

class _Customer extends StatelessWidget {
  const _Customer(this.customer);

  final GuestCustomer customer;

  @override
  Widget build(BuildContext context) {
    final c = customer;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: 6,
          children: [
            Text(c.name),
            Text(c.phone, textDirection: TextDirection.ltr),
          ],
        ),
        if (c.address case final address?) Text(address),
        if (c.distanceMeters case final meters?)
          Text(AppStrings.distance(meters)),
      ],
    );
  }
}

/// Subtotal, discount and delivery fee when there are any, then the total.
class _Totals extends StatelessWidget {
  const _Totals(this.order);

  final Order order;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (order.hasBreakdown) ...[
          _Line(AppStrings.subtotal, AppStrings.price(order.itemsTotal)),
          if (order.discountLabel case final label?)
            _Line(label, '− ${AppStrings.price(order.discount)}'),
          if (order.deliveryFee > 0)
            _Line(AppStrings.deliveryFee, AppStrings.price(order.deliveryFee)),
        ],
        DefaultTextStyle.merge(
          style: KitchenTicket._bold.copyWith(fontSize: 16),
          child: _Line(AppStrings.total, AppStrings.price(order.total)),
        ),
      ],
    );
  }
}

class _Line extends StatelessWidget {
  const _Line(this.label, this.amount);

  final String label;
  final String amount;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(child: Text(label)),
      const SizedBox(width: 8),
      Text(amount),
    ],
  );
}

/// The payment line in a box, so the driver or cashier sees what to collect.
class _Boxed extends StatelessWidget {
  const _Boxed(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(top: 4),
      padding: const EdgeInsets.symmetric(vertical: 2),
      decoration: BoxDecoration(
        border: Border.all(color: KitchenTicket._ink, width: 1.5),
      ),
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: KitchenTicket._bold,
      ),
    );
  }
}
