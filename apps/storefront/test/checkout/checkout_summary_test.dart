// The checkout totals (P3-09: one offer, the largest discount).
import 'package:core/core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:storefront/features/cart/domain/cart.dart';
import 'package:storefront/features/checkout/domain/checkout_summary.dart';

import '../cart/cart_test.dart' show menu, sel;

// TEMP fixtures, not owner data.
const tenOff = Offer(
  id: 'ten',
  name: 'TEMP',
  kind: OfferKind.amount,
  value: 1000,
);
const twentyOff = Offer(
  id: 'twenty',
  name: 'TEMP',
  kind: OfferKind.amount,
  value: 2000,
);

void main() {
  final now = DateTime(2026, 11, 28, 12);
  final cart = Cart.empty.add(
    CartLine(lineId: 'l1', selection: sel({'cheese': 1}), qty: 1),
  );

  CheckoutSummary summary({List<Offer> offers = const [], int? fee = 0}) =>
      CheckoutSummary.of(
        cart: cart,
        menu: menu(),
        offers: offers,
        deliveryFee: fee,
        now: now,
      );

  test('without an offer the total is the items plus the fee', () {
    final s = summary(fee: 2500);
    expect(s.subtotal, 10000);
    expect(s.applied, isNull);
    expect(s.discount, 0);
    expect(s.total, 12500);
  });

  test('the largest discount applies', () {
    final s = summary(offers: [tenOff, twentyOff]);
    expect(s.applied?.offer.id, 'twenty');
    expect(s.discount, 2000);
    expect(s.total, 8000);
  });

  test('the total waits for an unpriced delivery fee', () {
    final s = summary(fee: null);
    expect(s.deliveryFee, isNull);
    expect(s.total, isNull);
    expect(s.basis.deliveryFee, 0);
  });
}
