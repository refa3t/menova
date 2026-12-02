import 'package:core/core.dart';
import 'package:pricing/pricing.dart';

import '../../cart/domain/cart.dart';
import '../../cart/domain/cart_line_view.dart';
import '../../menu/domain/menu.dart';
import '../../offers/domain/cart_offer.dart';

/// The totals the guest sees at checkout: the items, the one offer that
/// applies (P3-09: the largest discount, automatic or the guest's coupon),
/// the delivery fee and what is left to pay. Pure: no I/O.
class CheckoutSummary {
  const CheckoutSummary._({
    required this.subtotal,
    required this.basis,
    required this.applied,
    required this.deliveryFee,
  });

  /// [deliveryFee] is 0 for pickup and null while a delivery is not
  /// priced yet (no location).
  factory CheckoutSummary.of({
    required Cart cart,
    required Menu menu,
    required List<Offer> offers,
    required Piasters? deliveryFee,
    required DateTime now,
  }) {
    final basis = cartBasis(
      cart,
      menu,
      deliveryFee: deliveryFee ?? 0,
      now: now,
    );
    return CheckoutSummary._(
      subtotal: CartLineView.pricedTotal([
        for (final l in cart.lines) CartLineView.resolve(l, menu),
      ]),
      basis: basis,
      applied: bestOffer(offers, basis),
      deliveryFee: deliveryFee,
    );
  }

  final Piasters subtotal;

  /// What the cart brings to an offer.
  final OfferBasis basis;

  /// The offer the order gets, if any.
  final AppliedOffer? applied;

  final Piasters? deliveryFee;

  Piasters get discount => applied?.discount ?? 0;

  /// Null until the delivery fee is known.
  Piasters? get total => switch (deliveryFee) {
    final fee? => subtotal - discount + fee,
    null => null,
  };
}
