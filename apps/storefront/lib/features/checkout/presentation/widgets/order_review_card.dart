import 'package:flutter/material.dart';

import '../../../../core/strings/app_strings.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/panel_card.dart';
import '../../../cart/domain/cart_line_view.dart';

/// "Your order": what the guest is paying for (the cart lines, priced
/// live), then the notes, coupon and totals given by the screen.
class OrderReviewCard extends StatelessWidget {
  const OrderReviewCard({
    super.key,
    required this.lines,
    required this.notes,
    required this.coupon,
    required this.totals,
  });

  final List<CartLineView> lines;
  final Widget notes;
  final Widget coupon;
  final List<Widget> totals;

  static String _details(CartLineView v) => [
    ?v.sizeName,
    ...v.optionNames,
    for (final (name, qty) in v.extras) AppStrings.extraLabel(name, qty),
    for (final name in v.removed) AppStrings.withoutLabel(name),
  ].join(' · ');

  @override
  Widget build(BuildContext context) {
    return PanelCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (i, v) in lines.indexed)
            Padding(
              padding: EdgeInsets.only(top: i == 0 ? 0 : 8),
              child: _Line(view: v, details: _details(v)),
            ),
          const SizedBox(height: 12),
          notes,
          const SizedBox(height: 4),
          coupon,
          const SizedBox(height: 8),
          ...totals,
          const SizedBox(height: 6),
          Row(
            children: [
              const Icon(
                Icons.payments_outlined,
                size: 16,
                color: AppColors.textMuted,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(AppStrings.paymentCash, style: AppText.muted),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Line extends StatelessWidget {
  const _Line({required this.view, required this.details});

  final CartLineView view;
  final String details;

  @override
  Widget build(BuildContext context) {
    final name = view.product == null
        ? AppStrings.productNotFound
        : AppStrings.localized(view.product!.name, view.product!.names);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Text(
                AppStrings.qtyTimes(view.line.qty, name),
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
            const SizedBox(width: 8),
            Text(
              view.price == null ? '—' : AppStrings.price(view.price!.total),
            ),
          ],
        ),
        if (details.isNotEmpty) Text(details, style: AppText.muted),
      ],
    );
  }
}
