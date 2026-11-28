import 'package:core/core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Product events for the limited trial (P1-H07): open product, add to
/// cart, start checkout, order placed, and errors. Never carries personal
/// data (no name, phone or address).
abstract interface class Analytics {
  /// Records [name] with [params]. Never throws: a lost event is dropped.
  void event(String name, [Map<String, Object> params = const {}]);
}

/// Default (tests, and before Firebase starts): records nothing.
class NoAnalytics implements Analytics {
  const NoAnalytics();

  @override
  void event(String name, [Map<String, Object> params = const {}]) {}
}

final analyticsProvider = Provider<Analytics>((ref) => const NoAnalytics());

/// Event names and helpers, in one place.
abstract final class AppEvents {
  static const currency = 'EGP';

  static Map<String, Object> item(String productId, String categoryId) => {
    'item_id': productId,
    'item_category': categoryId,
  };

  /// The `purchase` parameters for [orderId]. [order] is known when this
  /// device just built it, and gives the value.
  static Map<String, Object> purchase(String orderId, Order? order) => {
    'transaction_id': orderId,
    'currency': currency,
    if (order != null) ...{
      'value': pounds(order.total),
      'shipping': pounds(order.deliveryFee),
      'fulfillment': order.customer.fulfillment.name,
      if (order.offer case final o?) ...{
        'coupon': o.code ?? o.name,
        'discount': pounds(order.discount),
      },
    },
  };

  /// Money in pounds, as GA4 expects a decimal value.
  static double pounds(int piasters) => piasters / 100;

  /// Error text trimmed to GA4's 100-character parameter limit.
  static String clip(Object error) {
    final s = '$error';
    return s.length <= 100 ? s : s.substring(0, 100);
  }
}
