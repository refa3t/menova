import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/strings/app_strings.dart';
import '../../../core/theme/app_theme.dart';

/// Opens the order's 80mm kitchen ticket and the print dialog (P1-F06).
class PrintTicketButton extends StatelessWidget {
  const PrintTicketButton({super.key, required this.orderId});

  final String orderId;

  @override
  Widget build(BuildContext context) {
    return OutlinedButton.icon(
      onPressed: () => context.push('/ticket/$orderId'),
      style: OutlinedButton.styleFrom(
        minimumSize: minTouch,
        padding: const EdgeInsets.symmetric(horizontal: 12),
      ),
      icon: const Icon(Icons.print_outlined, size: 18),
      label: const Text(AppStrings.print),
    );
  }
}
