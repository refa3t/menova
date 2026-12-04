import 'package:core/core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:storefront/features/cart/domain/cart.dart';
import 'package:storefront/features/cart/domain/cart_line_view.dart';
import 'package:storefront/features/checkout/domain/order_builder.dart';
import 'package:storefront/features/menu/domain/menu.dart';

import '../cart/cart_test.dart' show def, ing, product, sel;

// Owner decision (2026-12-02): a stopped non-removable default makes its
// product unavailable (the fixture's cheese); a stopped removable default
// (its olive) leaves it on sale, only not to add.

Menu menuWith({bool cheese = true, bool olive = true}) => Menu.assemble(
  definitions: const {'cat': def},
  contents: const [
    CategoryContent(categoryId: 'cat', isVisible: true, displayOrder: 0),
  ],
  products: const [product],
  ingredients: [
    ing('cheese', available: cheese),
    ing('olive', available: olive),
    ing('pepper'),
  ],
  assets: const [],
);

void main() {
  final cart = Cart.empty.add(
    CartLine(lineId: 'l1', selection: sel({'cheese': 1, 'olive': 1}), qty: 1),
  );

  test('a stopped non-removable default takes the product off the menu', () {
    final m = menuWith(cheese: false);
    expect(m.productAvailable(product), isFalse);
    expect(m.categories.single.products, isEmpty);
    expect(m.findProduct('p1'), isNull);
  });

  test('the cart flags it and checkout refuses it at submit', () {
    final m = menuWith(cheese: false);
    expect(CartLineView.resolve(cart.lines.single, m).available, isFalse);
    expect(
      () => OrderBuilder.items(cart, m),
      throwsA(isA<OrderBuildException>()),
    );
    // Shown before the stop, gone at submit: a correction, not an order.
    final diffs = OrderBuilder.diff(cart, menuWith(), m);
    expect(diffs.single.current, isNull);
  });

  test('a stopped removable default keeps the product on sale', () {
    final m = menuWith(olive: false);
    expect(m.productAvailable(product), isTrue);
    expect(m.findProduct('p1')?.product.id, 'p1');
    expect(CartLineView.resolve(cart.lines.single, m).available, isTrue);
    expect(OrderBuilder.items(cart, m), hasLength(1));
    // Adding more of it is still refused.
    final more = Cart.empty.add(
      CartLine(lineId: 'l2', selection: sel({'cheese': 1, 'olive': 2}), qty: 1),
    );
    expect(CartLineView.resolve(more.lines.single, m).available, isFalse);
  });
}
