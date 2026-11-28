import 'package:core/core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pricing/pricing.dart';

import '../../../core/analytics/analytics.dart';
import '../../../core/time/clock.dart';
import '../../cart/presentation/cart_providers.dart';
import '../../delivery/presentation/delivery_controller.dart';
import '../../delivery/presentation/delivery_providers.dart';
import '../../menu/domain/menu.dart';
import '../../menu/presentation/menu_providers.dart';
import '../../offers/domain/cart_offer.dart';
import '../../offers/presentation/offers_providers.dart';
import '../domain/order_builder.dart';
import '../domain/order_gateway.dart';
import '../domain/price_diff.dart';
import 'checkout_providers.dart';
import 'checkout_state.dart';

final checkoutProvider =
    NotifierProvider.autoDispose<CheckoutController, CheckoutState>(
      CheckoutController.new,
    );

/// What is read fresh from the server before an order is sent.
typedef _Fresh = ({
  String uid,
  Menu menu,
  List<Offer> offers,
  StoreSettings? settings,
});

/// Sends the guest's order once (CLAUDE.md 5.2): re-prices the cart, the
/// delivery fee and the offer against fresh data, then writes the order
/// with one request id per cart content.
class CheckoutController extends Notifier<CheckoutState> {
  @override
  CheckoutState build() => const CheckoutIdle();

  /// [shownDeliveryFee] is the fee the guest saw and [shownOffer] the
  /// discount; both are checked against fresh data before sending, like
  /// the items.
  Future<void> confirm({
    required GuestCustomer customer,
    required String notes,
    int shownDeliveryFee = 0,
    AppliedOffer? shownOffer,
  }) async {
    if (state is CheckoutSending) return; // One send at a time (scenario 6).
    final checking = state is CheckoutPending;
    state = CheckoutSending(checking: checking);

    if (checking && await _foundEarlierAttempt()) return;

    final cart = ref.read(cartProvider);
    final shown = ref.read(menuProvider).value;
    final fresh = await _loadFresh(customer.fulfillment);
    if (fresh == null) {
      state = const CheckoutPending(); // Offline before reaching the server.
      return;
    }

    // Scenario 4: never confirm an order at an old price.
    final diffs = shown == null
        ? <PriceDiff>[]
        : OrderBuilder.diff(cart, shown, fresh.menu);
    var fee = 0;
    if (fresh.settings case final settings?) {
      final current = _currentDeliveryFee(customer, settings);
      if (current != shownDeliveryFee) {
        diffs.add(
          PriceDiff.delivery(shown: shownDeliveryFee, current: current),
        );
      }
      fee = current ?? 0;
    }
    if (diffs.isNotEmpty) {
      state = CheckoutPriceChanged(diffs);
      return;
    }

    final List<OrderItem> items;
    try {
      items = OrderBuilder.items(cart, fresh.menu);
    } on OrderBuildException {
      state = CheckoutPriceChanged(
        OrderBuilder.diff(cart, fresh.menu, fresh.menu),
      );
      return;
    }

    // P3-09: the one offer and its discount, checked again like a price.
    final now = ref.read(clockProvider).now();
    final offer = bestOffer(
      fresh.offers,
      OfferBasis.of(items, deliveryFee: fee, atMs: now.millisecondsSinceEpoch),
    );
    if (offer?.offer.id != shownOffer?.offer.id ||
        offer?.discount != shownOffer?.discount) {
      _syncCoupon(fresh.offers);
      state = CheckoutPriceChanged([
        PriceDiff.discount(
          shown: shownOffer?.discount ?? 0,
          current: offer?.discount ?? 0,
        ),
      ]);
      return;
    }

    final hash = OrderBuilder.payloadHash(
      items: items,
      customer: customer,
      notes: notes,
    );
    final order = OrderBuilder.build(
      requestId: ref.read(pendingRequestStoreProvider).idFor(hash),
      customerUid: fresh.uid,
      items: items,
      customer: customer,
      notes: notes,
      now: now,
      deliveryFee: fee,
      offer: offer,
    );
    await _send(order);
  }

  /// Scenario 2/7: an earlier attempt may have been created and its reply
  /// lost. Asks first; if it exists, it stands at its frozen prices. True
  /// when the checkout is settled (found, or still unreachable).
  Future<bool> _foundEarlierAttempt() async {
    final pending = ref.read(pendingRequestStoreProvider).load();
    if (pending == null) return false;
    try {
      final hash = await ref.read(orderGatewayProvider).find(pending.id);
      if (hash == null || hash != pending.hash) return false;
      _complete(pending.id);
    } on Object {
      state = const CheckoutPending();
    }
    return true;
  }

  /// Null when the server cannot be reached.
  Future<_Fresh?> _loadFresh(Fulfillment fulfillment) async {
    try {
      final uid = await ref.read(guestIdentityProvider).uid();
      final menu = await ref.read(freshMenuProvider)();
      final offers = await ref.read(freshOffersProvider)();
      final settings = fulfillment == Fulfillment.delivery
          ? await ref.read(storeSettingsRepositoryProvider).load()
          : null;
      return (uid: uid, menu: menu, offers: offers, settings: settings);
    } on Object catch (e) {
      debugPrint('checkout: before send failed: $e');
      return null;
    }
  }

  /// The fee for the guest's distance now, or null when out of range.
  int? _currentDeliveryFee(GuestCustomer customer, StoreSettings settings) {
    try {
      return deliveryFee(customer.distanceMeters ?? -1, settings.delivery);
    } on PricingException {
      return null;
    }
  }

  Future<void> _send(Order order) async {
    final result = await ref.read(orderGatewayProvider).submit(order);
    switch (result) {
      case Submitted(:final orderId):
        _complete(orderId, order: order);
      case NotConfirmed():
        state = const CheckoutPending();
      case Conflict():
        // The next attempt gets a fresh id.
        ref.read(pendingRequestStoreProvider).clear();
        state = const CheckoutConflict();
      case OfferUnavailable():
        // The offer was refused meanwhile: nothing was written. Read the
        // coupon again so the guest sees why, show the discount going, and
        // let them confirm without it.
        final code = couponOf(ref.read(couponProvider))?.code;
        if (code != null) ref.read(couponProvider.notifier).apply(code);
        state = CheckoutPriceChanged([
          PriceDiff.discount(shown: order.discount, current: 0),
        ]);
    }
  }

  /// The guest's coupon as the server has it now (changed, used up or
  /// gone), so the screen shows why it no longer applies.
  void _syncCoupon(List<Offer> fresh) {
    final code = couponOf(ref.read(couponProvider))?.code;
    if (code == null) return;
    ref
        .read(couponProvider.notifier)
        .refreshed(fresh.where((o) => o.code == code).firstOrNull);
  }

  /// The customer accepted the corrected prices: refresh the shown menu so
  /// the cart shows them; the next confirm uses a new request id because
  /// the content (prices) changed.
  void acceptCorrections() {
    reloadMenu(ref.invalidate);
    ref.read(deliveryProvider.notifier).reprice();
    state = const CheckoutIdle();
  }

  void dismiss() => state = const CheckoutIdle();

  /// The order is confirmed on this device: counted once here, whichever
  /// path confirmed it (first send, or a retry that found it). [order] is
  /// known when this device just built it, and gives the value.
  void _complete(String orderId, {Order? order}) {
    ref
        .read(analyticsProvider)
        .event('purchase', AppEvents.purchase(orderId, order));
    ref.read(pendingRequestStoreProvider).clear();
    ref.read(cartProvider.notifier).clear();
    ref.read(couponProvider.notifier).clear();
    state = CheckoutDone(orderId);
  }
}
