import 'package:flutter/material.dart';

import '../../../core/strings/app_strings.dart';
import '../domain/delivery_check.dart';
import '../domain/order_verification.dart';

/// Warnings from re-checking the order (amended SEC-02): a price that does
/// not match, a delivery fee that does not match the road distance, or a
/// distance that could not be measured.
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
          _ErrorBanner(AppStrings.deliveryMismatch(d.expectedFee, d.roadMeters!)),
        if (deliveryCheck?.result == DeliveryCheckResult.unverified)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(
              AppStrings.deliveryUnverified,
              style: Theme.of(context).textTheme.bodySmall,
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
    final scheme = Theme.of(context).colorScheme;
    return Container(
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.all(8),
      color: scheme.errorContainer,
      child: Text(
        text,
        style: TextStyle(
          color: scheme.onErrorContainer,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
