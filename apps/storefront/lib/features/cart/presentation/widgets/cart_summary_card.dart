import 'package:flutter/material.dart';

import '../../../../core/strings/app_strings.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/panel_card.dart';
import '../../../../core/widgets/total_row.dart';
import 'checkout_button.dart';

/// The cart's totals: items, a note that delivery and coupon are priced at
/// checkout, and the total so far. [withButton] adds the title, checkout
/// button and payment note (the desktop side summary).
class CartSummaryCard extends StatelessWidget {
  const CartSummaryCard({
    super.key,
    required this.itemCount,
    required this.total,
    required this.canCheckout,
    this.withButton = false,
  });

  final int itemCount;
  final int total;
  final bool canCheckout;
  final bool withButton;

  @override
  Widget build(BuildContext context) {
    return PanelCard(
      raised: withButton,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (withButton)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(AppStrings.orderSummary, style: AppText.sectionTitle),
            ),
          TotalRow(
            withButton ? AppStrings.itemsOf(itemCount) : AppStrings.itemsTotal,
            total,
          ),
          TotalRow(
            AppStrings.deliveryAndCoupon,
            null,
            muted: true,
            trailing: AppStrings.atCheckout,
          ),
          TotalRow(AppStrings.totalSoFar, total, strong: true),
          if (withButton) ...[
            const SizedBox(height: 12),
            CheckoutButton(total: total, enabled: canCheckout),
            const SizedBox(height: 8),
            Row(
              children: [
                const Icon(
                  Icons.payments_outlined,
                  size: 16,
                  color: AppColors.textMuted,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(AppStrings.paymentCash, style: AppText.muted),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
