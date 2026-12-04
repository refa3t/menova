import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// "← Back to Menu" style text link (44 px tall); the arrow follows the
/// reading direction.
class BackLink extends StatelessWidget {
  const BackLink({super.key, required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: TextButton.icon(
        onPressed: onTap,
        style: TextButton.styleFrom(
          foregroundColor: AppColors.text,
          minimumSize: const Size(44, 44),
          padding: const EdgeInsets.symmetric(horizontal: 4),
          textStyle: const TextStyle(fontWeight: FontWeight.w500),
        ),
        icon: const Icon(Icons.arrow_back, size: 20),
        label: Text(label),
      ),
    );
  }
}
