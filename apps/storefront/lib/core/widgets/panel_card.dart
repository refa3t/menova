import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// White card with the panel radius and border (cart lines, summaries).
class PanelCard extends StatelessWidget {
  const PanelCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(14),
    this.borderColor = AppColors.border,
    this.raised = false,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color borderColor;

  /// Adds the soft shadow (a side summary).
  final bool raised;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: AppColors.card,
        border: Border.all(color: borderColor),
        borderRadius: BorderRadius.circular(AppRadii.panel),
        boxShadow: raised ? AppShadows.soft : null,
      ),
      child: child,
    );
  }
}
