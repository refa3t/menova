import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/strings/app_strings.dart';
import '../../../../core/theme/app_theme.dart';

/// "Checkout · EGP 585"; disabled while a line is unavailable, with the
/// reason above it.
class CheckoutButton extends StatelessWidget {
  const CheckoutButton({super.key, required this.total, required this.enabled});

  final int total;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (!enabled)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(
              AppStrings.cartHasUnavailable,
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppColors.error),
            ),
          ),
        FilledButton(
          onPressed: enabled ? () => context.push('/checkout') : null,
          style: FilledButton.styleFrom(
            minimumSize: const Size.fromHeight(52),
            textStyle: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
            ),
          ),
          child: Text(AppStrings.withAmount(AppStrings.checkout, total)),
        ),
      ],
    );
  }
}
