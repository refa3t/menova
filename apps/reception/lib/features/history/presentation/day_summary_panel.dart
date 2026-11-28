import 'package:core/core.dart';
import 'package:flutter/material.dart';

import '../../../core/strings/app_strings.dart';
import '../domain/order_history.dart';

/// The day's numbers: orders, sales, cash, delivery and pickup, and a count
/// per status.
class DaySummaryPanel extends StatelessWidget {
  const DaySummaryPanel({
    super.key,
    required this.title,
    required this.summary,
  });

  final String title;
  final DaySummary summary;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(title, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 12),
            Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                _Stat(AppStrings.ordersCount, '${summary.count}'),
                _Stat(
                  AppStrings.sales,
                  AppStrings.price(summary.sales),
                  note: AppStrings.salesNote,
                ),
                _Stat(AppStrings.cashCollected, AppStrings.price(summary.cash)),
                _Stat(
                  AppStrings.fulfillment(Fulfillment.delivery),
                  '${summary.delivery}',
                ),
                _Stat(
                  AppStrings.fulfillment(Fulfillment.pickup),
                  '${summary.pickup}',
                ),
              ],
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final e in summary.byStatus.entries)
                  Chip(
                    label: Text(
                      AppStrings.countOf(
                        AppStrings.orderStatus(e.key),
                        e.value,
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat(this.label, this.value, {this.note});

  final String label;
  final String value;
  final String? note;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      constraints: const BoxConstraints(minWidth: 140),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(label, style: theme.textTheme.bodySmall),
          Text(value, style: theme.textTheme.titleLarge),
          if (note case final n?) Text(n, style: theme.textTheme.bodySmall),
        ],
      ),
    );
  }
}
