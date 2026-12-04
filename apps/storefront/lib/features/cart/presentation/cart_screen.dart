import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/strings/app_strings.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/back_link.dart';
import '../../../core/widgets/top_bar.dart';
import '../../menu/domain/menu.dart';
import '../../menu/presentation/menu_providers.dart';
import '../../menu/presentation/product_preview.dart';
import '../domain/cart.dart';
import '../domain/cart_line_view.dart';
import 'cart_providers.dart';
import 'widgets/cart_line_card.dart';
import 'widgets/cart_summary_card.dart';
import 'widgets/checkout_button.dart';
import 'widgets/empty_cart.dart';

/// The cart (P0-08 b): line cards and a summary; on desktop the summary
/// sits beside the lines with the checkout button.
class CartScreen extends ConsumerWidget {
  const CartScreen({super.key});

  static void _back(BuildContext context) =>
      context.canPop() ? context.pop() : context.go('/');

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cart = ref.watch(cartProvider);
    final menu = ref.watch(menuProvider);
    return Scaffold(
      appBar: TopBar(active: NavItem.menu, onBack: () => _back(context)),
      body: menu.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, _) => Center(child: Text(AppStrings.menuLoadError)),
        data: (menu) => cart.lines.isEmpty
            ? const EmptyCart()
            : _CartBody(cart: cart, menu: menu, onBack: () => _back(context)),
      ),
    );
  }
}

class _CartBody extends StatelessWidget {
  const _CartBody({
    required this.cart,
    required this.menu,
    required this.onBack,
  });

  final Cart cart;
  final Menu menu;
  final VoidCallback onBack;

  Widget? _preview(CartLineView v) => v.product == null
      ? null
      : ProductPreview(
          menu: menu,
          definition: v.category!.definition,
          product: v.product!,
          selection: v.line.selection,
        );

  @override
  Widget build(BuildContext context) {
    final views = [for (final l in cart.lines) CartLineView.resolve(l, menu)];
    final total = CartLineView.availableTotal(views);
    final canCheckout = views.every((v) => v.available);
    final width = MediaQuery.sizeOf(context).width;
    final wide = width >= AppLayout.desktop;
    final gutter = AppLayout.gutter(width);
    final header = Row(
      crossAxisAlignment: CrossAxisAlignment.baseline,
      textBaseline: TextBaseline.alphabetic,
      children: [
        Expanded(child: Text(AppStrings.yourCart, style: AppText.pageTitle)),
        if (!wide)
          Text(
            AppStrings.itemCount(cart.itemCount),
            style: const TextStyle(color: AppColors.textMuted),
          ),
      ],
    );
    final lines = [
      for (final v in views)
        Padding(
          padding: const EdgeInsets.only(top: 12),
          child: CartLineCard(view: v, preview: _preview(v), wide: wide),
        ),
    ];
    final summary = CartSummaryCard(
      itemCount: cart.itemCount,
      total: total,
      canCheckout: canCheckout,
      withButton: wide,
    );

    if (wide) {
      return Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: AppLayout.maxWidth),
          child: SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(gutter, 20, gutter, 32),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      BackLink(label: AppStrings.backToMenu, onTap: onBack),
                      const SizedBox(height: 6),
                      header,
                      const SizedBox(height: 2),
                      ...lines,
                    ],
                  ),
                ),
                const SizedBox(width: 28),
                SizedBox(
                  width: AppLayout.summaryWidth,
                  child: Padding(
                    padding: const EdgeInsets.only(top: 66),
                    child: summary,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }
    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: EdgeInsets.fromLTRB(gutter, 12, gutter, 16),
            children: [header, ...lines, const SizedBox(height: 12), summary],
          ),
        ),
        Container(
          decoration: const BoxDecoration(
            color: AppColors.page,
            border: Border(top: BorderSide(color: AppColors.border)),
          ),
          child: SafeArea(
            top: false,
            child: Padding(
              padding: EdgeInsets.fromLTRB(gutter, 10, gutter, 14),
              child: CheckoutButton(total: total, enabled: canCheckout),
            ),
          ),
        ),
      ],
    );
  }
}
