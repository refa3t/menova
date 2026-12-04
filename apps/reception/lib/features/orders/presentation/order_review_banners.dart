import 'package:flutter/material.dart';

import '../../../core/strings/app_strings.dart';
import '../../../core/theme/app_theme.dart';
import '../domain/delivery_check.dart';
import '../domain/order_verification.dart';

/// Warnings from re-checking the order (amended SEC-02): a price that does
/// not match, a delivery fee that does not match the road distance, or a
/// distance that could not be measured. Shown at the card's top, before the
/// items and the buttons.
class OrderReviewBanners extends StatelessWidget {
  const OrderReviewBanners({super.key, this.verification, this.deliveryCheck});

  final OrderVerification? verification;
  final DeliveryCheck? deliveryCheck;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (verification case final v? when !v.matches)
          _ErrorBanner(
            v.computedTotal == null
                ? AppStrings.priceUnverifiable
                : AppStrings.priceMismatch(v.computedTotal!),
          ),
        if (deliveryCheck case final d?
            when d.result == DeliveryCheckResult.mismatch)
          _ErrorBanner(
            AppStrings.deliveryMismatch(d.expectedFee, d.roadMeters!),
          ),
        if (deliveryCheck?.result == DeliveryCheckResult.unverified)
          const Padding(
            padding: EdgeInsets.only(top: 8),
            child: Text(
              AppStrings.deliveryUnverified,
              style: TextStyle(fontSize: 12, color: AppColors.textMuted),
            ),
          ),
      ],
    );
  }
}

class _ErrorBanner extends StatelessWidget {
  const _ErrorBanner(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    const style = TextStyle(
      color: AppColors.error,
      fontWeight: FontWeight.w700,
    );
    return Container(
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.errorSoft,
        borderRadius: BorderRadius.circular(AppRadii.tag),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.warning_amber_rounded,
            size: 18,
            color: AppColors.error,
          ),
          const SizedBox(width: 6),
          Expanded(child: Text(text, style: style)),
        ],
      ),
    );
  }
}
