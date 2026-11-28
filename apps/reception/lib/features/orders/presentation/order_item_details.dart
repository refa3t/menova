import 'package:core/core.dart';
import 'package:flutter/material.dart';

import '../../../core/strings/app_strings.dart';
import 'order_labels.dart';

/// One item in full (FR-OR-03): size and options, kept defaults, added
/// extras, and removed defaults as "بدون X" in a distinct colour.
class OrderItemDetails extends StatelessWidget {
  const OrderItemDetails({super.key, required this.item});

  final OrderItem item;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(item.title, style: theme.textTheme.titleMedium),
          if (item.choices.isNotEmpty) Text(item.choices),
          if (item.kept.isNotEmpty)
            Text(
              '${AppStrings.includes}: '
              '${item.kept.keys.map(item.ingredientName).join('، ')}',
              style: theme.textTheme.bodySmall,
            ),
          for (final e in item.extras.entries)
            Text(
              item.extraLabel(e.key, e.value),
              style: TextStyle(
                color: scheme.primary,
                fontWeight: FontWeight.w600,
              ),
            ),
          for (final id in item.removed)
            Container(
              margin: const EdgeInsets.only(top: 2),
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
              color: scheme.errorContainer,
              child: Text(
                item.withoutLabel(id),
                style: TextStyle(
                  color: scheme.onErrorContainer,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          if (item.notesLabel case final notes?)
            Text(notes, style: const TextStyle(fontStyle: FontStyle.italic)),
        ],
      ),
    );
  }
}
