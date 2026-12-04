import 'package:core/core.dart';
import 'package:flutter/material.dart';

import '../../../../core/strings/app_strings.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/panel_card.dart';
import '../../../../core/widgets/total_row.dart';

/// What was ordered and the totals, all from the frozen order snapshot (no
/// recalculation, SEC-03).
class OrderedItemsCard extends StatelessWidget {
  const OrderedItemsCard({super.key, required this.order});

  final Order order;

  static String _details(OrderItem item) {
    String name(String id) => item.ingredientNames[id] ?? id;
    return [
      ?item.sizeName,
      for (final choice in item.selection.options.values)
        ?item.optionNames[choice],
      for (final e in item.extras.entries)
        AppStrings.extraLabel(name(e.key), e.value),
      for (final id in item.removed) AppStrings.withoutLabel(name(id)),
    ].join(' · ');
  }

  @override
  Widget build(BuildContext context) {
    return PanelCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (i, item) in order.items.indexed)
            Padding(
              padding: EdgeInsets.only(top: i == 0 ? 0 : 8),
              child: _Item(item: item, details: _details(item)),
            ),
          if (order.items.isNotEmpty) const SizedBox(height: 8),
          TotalRow(AppStrings.itemsTotal, order.itemsTotal),
          if (order.discount > 0)
            TotalRow(
              order.offer == null
                  ? AppStrings.discount
                  : AppStrings.discountOf(order.offer!.name),
              order.discount,
              minus: true,
            ),
          if (order.customer.fulfillment == Fulfillment.delivery)
            TotalRow(AppStrings.deliveryFee, order.deliveryFee),
          TotalRow(AppStrings.orderTotal, order.total, strong: true),
        ],
      ),
    );
  }
}

class _Item extends StatelessWidget {
  const _Item({required this.item, required this.details});

  final OrderItem item;
  final String details;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Text(
                AppStrings.qtyTimes(item.qty, item.productName),
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
            const SizedBox(width: 8),
            Text(AppStrings.price(item.price.total)),
          ],
        ),
        if (details.isNotEmpty) Text(details, style: AppText.muted),
      ],
    );
  }
}
