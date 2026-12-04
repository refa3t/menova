import 'package:flutter/material.dart';

import '../../../../core/strings/app_strings.dart';
import '../../../../core/theme/app_theme.dart';
import '../checkout_state.dart';

/// "Place order · EGP 615" with today's states: sending (locked),
/// checking, waiting to send with Try again (CLAUDE.md 5.2).
class PlaceOrderButton extends StatelessWidget {
  const PlaceOrderButton({
    super.key,
    required this.state,
    required this.total,
    required this.onPressed,
  });

  final CheckoutState state;

  /// Null until the delivery fee is priced.
  final int? total;

  /// Null disables the button (empty cart).
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final sending = state is CheckoutSending;
    final label = switch (state) {
      CheckoutSending(checking: true) => AppStrings.checkingOrder,
      CheckoutSending() => AppStrings.sendingOrder,
      CheckoutPending() => AppStrings.retrySend,
      _ => switch (total) {
        final t? => AppStrings.withAmount(AppStrings.confirmOrder, t),
        null => AppStrings.confirmOrder,
      },
    };
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (state is CheckoutPending)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(
              AppStrings.pendingSend,
              textAlign: TextAlign.center,
              style: AppText.muted,
            ),
          ),
        FilledButton(
          onPressed: sending ? null : onPressed,
          style: FilledButton.styleFrom(
            minimumSize: const Size.fromHeight(52),
            textStyle: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
            ),
          ),
          child: Text(label),
        ),
      ],
    );
  }
}
