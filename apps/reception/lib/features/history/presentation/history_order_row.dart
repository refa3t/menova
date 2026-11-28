import 'package:core/core.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/strings/app_strings.dart';
import '../../orders/presentation/order_card.dart';
import '../domain/order_history.dart';

/// One order in the history list; tapping opens its read-only detail.
class HistoryOrderRow extends StatelessWidget {
  const HistoryOrderRow({super.key, required this.entry});

  final DayOrder entry;

  @override
  Widget build(BuildContext context) {
    final o = entry.order;
    return Card(
      child: ListTile(
        minTileHeight: 56,
        onTap: () => showDialog<void>(
          context: context,
          builder: (_) => HistoryOrderDetail(order: o),
        ),
        leading: Text(
          AppStrings.time(entry.at),
          textDirection: TextDirection.ltr,
        ),
        title: Text('${AppStrings.reference(o.id)} · ${o.customer.name}'),
        subtitle: Text(
          '${o.customer.phone} · ${AppStrings.fulfillment(o.customer.fulfillment)}',
        ),
        trailing: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(AppStrings.price(orderAmount(o))),
            Text(
              '${AppStrings.orderStatus(o.status)} · '
              '${AppStrings.paymentStatus(o.paymentStatus)}',
            ),
          ],
        ),
      ),
    );
  }
}

/// The order's full card, read-only (the same card the board shows), with
/// printing its ticket.
class HistoryOrderDetail extends StatelessWidget {
  const HistoryOrderDetail({super.key, required this.order});

  final Order order;

  void _print(BuildContext context) {
    final router = GoRouter.of(context);
    Navigator.of(context).pop();
    router.push('/ticket/${order.id}');
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Flexible(
              child: SingleChildScrollView(child: OrderCard(order: order)),
            ),
            Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  FilledButton.icon(
                    onPressed: () => _print(context),
                    icon: const Icon(Icons.print_outlined),
                    label: const Text(AppStrings.print),
                  ),
                  const Spacer(),
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text(AppStrings.close),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
