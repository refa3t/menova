/// A price difference found when re-pricing the cart against fresh data
/// right before sending (scenario 4, CLAUDE.md 5.2): an item line, the
/// delivery fee or the offer's discount.
class PriceDiff {
  const PriceDiff({
    required this.lineId,
    required this.productName,
    required this.shown,
    required this.current,
  });

  /// The delivery fee changed; [current] is null when out of range.
  const PriceDiff.delivery({required this.shown, required this.current})
    : lineId = deliveryLineId,
      productName = deliveryLineId;

  /// The offer's discount changed or went.
  const PriceDiff.discount({required int this.shown, required int this.current})
    : lineId = discountLineId,
      productName = discountLineId;

  /// Line id of the delivery fee.
  static const deliveryLineId = 'delivery';

  /// Line id of the offer's discount (P3-09).
  static const discountLineId = 'discount';

  final String lineId;
  final String productName;

  /// Total the customer saw (piasters), null if the line could not be priced.
  final int? shown;

  /// Total from fresh data, null if the line is no longer available.
  final int? current;

  bool get isDelivery => lineId == deliveryLineId;

  bool get isDiscount => lineId == discountLineId;
}
