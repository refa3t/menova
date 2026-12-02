import 'package:flutter/material.dart';

import '../../../../core/strings/app_strings.dart';
import '../../domain/price_diff.dart';

/// Shows what changed since the guest saw the prices (scenarios 4 and 9).
/// True when they accept the new prices, false to go back to the cart.
Future<bool> showPriceChangesDialog(
  BuildContext context,
  List<PriceDiff> diffs,
) async {
  final accepted = await showDialog<bool>(
    context: context,
    barrierDismissible: false,
    builder: (context) => AlertDialog(
      title: Text(AppStrings.pricesChanged),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(AppStrings.pricesChangedBody),
          const SizedBox(height: 12),
          for (final d in diffs)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Text(_describe(d)),
            ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: Text(AppStrings.backToCart),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, true),
          child: Text(AppStrings.acceptNewPrices),
        ),
      ],
    ),
  );
  return accepted == true;
}

String _describe(PriceDiff d) {
  final name = d.isDelivery
      ? AppStrings.deliveryFee
      : d.isDiscount
      ? AppStrings.discount
      : d.productName;
  final current = d.current;
  if (current == null) {
    return '$name: '
        '${d.isDelivery ? AppStrings.outOfRange : AppStrings.noLongerAvailable}';
  }
  final shown = d.shown == null ? '—' : AppStrings.price(d.shown!);
  return '$name: $shown ← ${AppStrings.price(current)}';
}
