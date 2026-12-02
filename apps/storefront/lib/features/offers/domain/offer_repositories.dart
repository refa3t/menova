import 'package:core/core.dart';

/// The automatic offers the guest may see (P3-09).
abstract interface class OfferRepository {
  /// The automatic offers switched on, live.
  Stream<List<Offer>> watchActive();

  /// The same, straight from the server, for the check before sending.
  Future<List<Offer>> activeFromServer();
}

/// Coupons, readable only by their exact code (P3-09).
abstract interface class CouponRepository {
  /// The coupon with [code] (as `couponCode` gives it), or null. With
  /// [fromServer] the local cache is skipped.
  Future<Offer?> coupon(String code, {bool fromServer = false});
}
