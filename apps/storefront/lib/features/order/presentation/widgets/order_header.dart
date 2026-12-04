import 'package:flutter/material.dart';

import '../../../../core/strings/app_strings.dart';
import '../../../../core/theme/app_theme.dart';

/// Success (or cancelled) mark, title and the large order number.
class OrderHeader extends StatelessWidget {
  const OrderHeader({
    super.key,
    required this.orderId,
    required this.cancelled,
  });

  final String orderId;
  final bool cancelled;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 8, bottom: 4),
      child: Column(
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: cancelled ? AppColors.errorTint : AppColors.doneTint,
            ),
            child: Icon(
              cancelled ? Icons.close : Icons.check,
              size: 30,
              color: cancelled ? AppColors.error : AppColors.done,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            cancelled ? AppStrings.orderTitle : AppStrings.orderReceived,
            textAlign: TextAlign.center,
            style: AppText.pageTitle.copyWith(fontSize: 22),
          ),
          const SizedBox(height: 4),
          Text(
            AppStrings.orderReference,
            style: const TextStyle(color: AppColors.textMuted),
          ),
          SelectableText(
            '#${AppStrings.shortReference(orderId)}',
            textDirection: TextDirection.ltr,
            style: const TextStyle(
              fontSize: 30,
              fontWeight: FontWeight.w800,
              letterSpacing: 1.2,
            ),
          ),
          Text(AppStrings.keepReference, style: AppText.muted),
        ],
      ),
    );
  }
}
