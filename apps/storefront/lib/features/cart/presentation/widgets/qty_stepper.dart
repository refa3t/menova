import 'package:flutter/material.dart';

import '../../../../core/strings/app_strings.dart';
import '../../../../core/theme/app_theme.dart';

/// Pill quantity stepper with 44 px buttons.
class QtyStepper extends StatelessWidget {
  const QtyStepper({super.key, required this.qty, required this.onChanged});

  final int qty;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    Widget button(IconData icon, String tooltip, int next) => SizedBox.square(
      dimension: 44,
      child: IconButton(
        tooltip: tooltip,
        padding: EdgeInsets.zero,
        color: AppColors.primary,
        icon: Icon(icon, size: 20),
        onPressed: () => onChanged(next),
      ),
    );
    return Container(
      decoration: BoxDecoration(
        color: AppColors.card,
        border: Border.all(color: AppColors.border),
        borderRadius: BorderRadius.circular(AppRadii.pill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          button(Icons.remove, AppStrings.remove, qty - 1),
          ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 24),
            child: Text(
              '$qty',
              textAlign: TextAlign.center,
              semanticsLabel: '${AppStrings.quantity} $qty',
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
          button(Icons.add, AppStrings.add, qty + 1),
        ],
      ),
    );
  }
}
