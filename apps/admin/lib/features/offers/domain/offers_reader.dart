import 'package:core/core.dart';

import 'offer_list.dart';

/// Automatic offers and coupons, live (read side; saves go through the
/// audited writer).
abstract interface class OffersReader {
  /// Every offer of [list], in no particular order.
  Stream<List<Offer>> watch(OfferList list);

  /// A fresh unique id for a new automatic offer (a coupon's id is its
  /// code).
  String newOfferId();
}
