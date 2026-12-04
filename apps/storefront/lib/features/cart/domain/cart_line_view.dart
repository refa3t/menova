import 'package:core/core.dart';
import 'package:pricing/pricing.dart';

import '../../../core/strings/app_strings.dart';

import '../../menu/domain/menu.dart';
import 'cart.dart';

/// A cart line resolved against the current menu, for display. Generic: it
/// knows sizes, options and ingredients, never a specific category.
class CartLineView {
  const CartLineView({
    required this.line,
    required this.available,
    this.category,
    this.product,
    this.sizeName,
    this.optionNames = const [],
    this.extras = const [],
    this.removed = const [],
    this.price,
  });

  final CartLine line;

  /// False when the product, an ingredient or the price is no longer valid.
  final bool available;
  final MenuCategory? category;
  final Product? product;
  final String? sizeName;
  final List<String> optionNames;

  /// (name, extra qty) for ingredients above the default.
  final List<(String, int)> extras;

  /// Names of removed defaults, shown as "بدون X".
  final List<String> removed;

  /// Live price for the line quantity; frozen only at order confirmation.
  final PriceBreakdown? price;

  /// The price of one item, for "EGP 110 each" (display only; the line
  /// total is rounded once, so this is the line total shared out).
  Piasters? get unitPrice => switch (price) {
    final p? when line.qty > 0 => (p.total / line.qty).round(),
    _ => null,
  };

  static CartLineView resolve(CartLine line, Menu menu) {
    final found = menu.findProduct(line.selection.productId);
    if (found == null) return CartLineView(line: line, available: false);
    final (:category, :product) = found;
    final s = line.selection;
    final def = category.definition;
    String name(String id) => switch (menu.ingredients[id]) {
      final i? => AppStrings.localized(i.name, i.names),
      null => id,
    };
    PriceBreakdown? price;
    try {
      price = priceItem(
        definition: def,
        product: product,
        ingredients: menu.ingredients,
        selection: s,
        itemQty: line.qty,
      );
    } on PricingException {
      price = null;
    }
    final extras = s.extras(product.defaults);
    final unavailable = extras.keys.any((id) => !menu.ingredientAvailable(id));
    return CartLineView(
      line: line,
      available: price != null && !unavailable,
      category: category,
      product: product,
      sizeName: [
        for (final x in def.sizes)
          if (x.id == s.sizeId) AppStrings.localized(x.name, x.names),
      ].firstOrNull,
      optionNames: [
        for (final g in def.optionGroups)
          // Show only real choices, not the default of a 1-choice group.
          if (g.choices.length > 1)
            if (g.choices.where((c) => c.id == s.options[g.id]).firstOrNull
                case final choice?)
              AppStrings.localized(choice.name, choice.names),
      ],
      extras: [for (final e in extras.entries) (name(e.key), e.value)],
      removed: [for (final id in s.removed(product.defaults)) name(id)],
      price: price,
    );
  }

  /// The sum of the priced lines (an unpriceable line counts for nothing).
  static Piasters pricedTotal(Iterable<CartLineView> views) =>
      views.fold(0, (sum, v) => sum + (v.price?.total ?? 0));

  /// The sum of the lines that can be ordered now.
  static Piasters availableTotal(Iterable<CartLineView> views) =>
      views.fold(0, (sum, v) => sum + (v.available ? v.price!.total : 0));
}
