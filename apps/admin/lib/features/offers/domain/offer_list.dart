import 'package:core/core.dart';

import '../../audit/domain/audited_change.dart';

/// The two kinds of offer the admin manages (P3-09): automatic offers
/// (`offers`) and coupons (`coupons`).
enum OfferList {
  auto('offers', 'saveOffer', 'auto'),
  coupons('coupons', 'saveCoupon', 'coupon');

  const OfferList(this.collection, this.action, this.routeSegment);

  final String collection;

  /// The audit action of a save.
  final String action;

  /// The path segment of its edit page (`/offers/{segment}/{id}`).
  final String routeSegment;

  static OfferList of(Offer o) => o.isCoupon ? coupons : auto;

  String pathOf(Offer o) => '$collection/${o.id}';

  /// The edit page of [o].
  static String editRouteOf(Offer o) => '/offers/${of(o).routeSegment}/${o.id}';

  /// The audited save of [o] from [before] (null for a new one).
  AuditedChange saveChange(Offer o, {Offer? before}) => AuditedChange(
    action: action,
    path: pathOf(o),
    before: before?.toJson(),
    after: o.toJson(),
  );
}

/// The audited save that stops or restarts [o].
AuditedChange offerActiveChange(Offer o, bool isActive) {
  final list = OfferList.of(o);
  return AuditedChange(
    action: list.action,
    path: list.pathOf(o),
    before: o.toJson(),
    after: {...o.toJson(), 'isActive': isActive},
  );
}
