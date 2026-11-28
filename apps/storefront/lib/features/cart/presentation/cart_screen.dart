import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/strings/app_strings.dart';
import '../../menu/presentation/menu_providers.dart';
import '../../menu/presentation/product_preview.dart';
import '../domain/cart_line_view.dart';
import 'cart_line_tile.dart';
import 'cart_providers.dart';

class CartScreen extends ConsumerWidget {
  const CartScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cart = ref.watch(cartProvider);
    final menu = ref.watch(menuProvider);
    return Scaffold(
      appBar: AppBar(title: Text(AppStrings.cart)),
      body: menu.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, _) => Center(child: Text(AppStrings.menuLoadError)),
        data: (menu) {
          if (cart.lines.isEmpty) {
            return Center(child: Text(AppStrings.cartEmpty));
          }
          final views = [
            for (final l in cart.lines) CartLineView.resolve(l, menu),
          ];
          final subtotal = CartLineView.availableTotal(views);
          final canCheckout = views.every((v) => v.available);
          return Column(
            children: [
              Expanded(
                child: ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: views.length,
                  separatorBuilder: (_, _) => const Divider(height: 24),
                  itemBuilder: (context, i) => CartLineTile(
                    view: views[i],
                    preview: views[i].product == null
                        ? null
                        : ProductPreview(
                            menu: menu,
                            definition: views[i].category!.definition,
                            product: views[i].product!,
                            selection: views[i].line.selection,
                          ),
                  ),
                ),
              ),
              SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Text(AppStrings.subtotal),
                          const Spacer(),
                          Text(
                            AppStrings.price(subtotal),
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                        ],
                      ),
                      if (!canCheckout)
                        Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: Text(AppStrings.cartHasUnavailable),
                        ),
                      const SizedBox(height: 8),
                      FilledButton(
                        onPressed: canCheckout
                            ? () => context.push('/checkout')
                            : null,
                        style: FilledButton.styleFrom(
                          minimumSize: const Size.fromHeight(52),
                        ),
                        child: Text(AppStrings.checkout),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
