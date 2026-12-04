import 'package:flutter/material.dart';

import '../strings/app_strings.dart';
import '../theme/app_theme.dart';

/// One line of a totals block; an unknown [amount] shows as "—". The
/// [strong] line is the total, under a rule.
class TotalRow extends StatelessWidget {
  const TotalRow(
    this.label,
    this.amount, {
    super.key,
    this.strong = false,
    this.minus = false,
    this.muted = false,
    this.trailing,
  });

  final String label;
  final int? amount;
  final bool strong;

  /// Taken off the total (a discount).
  final bool minus;

  /// A small grey note line.
  final bool muted;

  /// Text shown instead of an amount ("at checkout").
  final String? trailing;

  @override
  Widget build(BuildContext context) {
    final style = strong
        ? AppText.total
        : muted
        ? AppText.muted
        : Theme.of(context).textTheme.bodyMedium;
    final value =
        trailing ??
        (amount == null
            ? '—'
            : '${minus ? '− ' : ''}${AppStrings.price(amount!)}');
    final row = Row(
      children: [
        Expanded(child: Text(label, style: style)),
        const SizedBox(width: 8),
        Text(value, style: style),
      ],
    );
    if (!strong) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 3),
        child: row,
      );
    }
    return Container(
      margin: const EdgeInsets.only(top: 6),
      padding: const EdgeInsets.only(top: 10),
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: AppColors.border)),
      ),
      child: row,
    );
  }
}
