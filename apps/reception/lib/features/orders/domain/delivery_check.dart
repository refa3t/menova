import 'package:core/core.dart';
import 'package:pricing/pricing.dart';

enum DeliveryCheckResult { matches, mismatch, unverified }

/// Re-check of a delivery fee (amended SEC-02): the road distance is
/// measured again from the store to the guest's location and priced with
/// the same pricing library.
class DeliveryCheck {
  const DeliveryCheck(this.result, {this.expectedFee, this.roadMeters});

  const DeliveryCheck.unverified() : this(DeliveryCheckResult.unverified);

  final DeliveryCheckResult result;

  /// Fee for the re-measured distance; null when it is out of range.
  final Piasters? expectedFee;
  final int? roadMeters;
}

/// Road distance between two points (OSRM in production).
abstract interface class RouteDistance {
  /// Meters by road from [from] to [to]; throws when it cannot be measured.
  Future<int> roadMeters(LatLng from, LatLng to);
}

/// What a delivery re-check depends on, so status changes do not measure
/// the route again.
typedef DeliveryCheckKey = ({String id, LatLng to, int fee});

/// The re-check key for [order]; null for pickup or a missing location.
DeliveryCheckKey? deliveryCheckKey(Order order) {
  final to = order.customer.location;
  if (order.customer.fulfillment != Fulfillment.delivery || to == null) {
    return null;
  }
  return (id: order.id, to: to, fee: order.deliveryFee);
}

/// Compares the fee the guest paid with the fee for [roadMeters] under
/// [settings].
DeliveryCheck checkDelivery(
  Piasters orderFee,
  StoreSettings settings,
  int roadMeters,
) {
  try {
    final fee = deliveryFee(roadMeters, settings.delivery);
    return DeliveryCheck(
      fee == orderFee
          ? DeliveryCheckResult.matches
          : DeliveryCheckResult.mismatch,
      expectedFee: fee,
      roadMeters: roadMeters,
    );
  } on PricingException {
    return DeliveryCheck(DeliveryCheckResult.mismatch, roadMeters: roadMeters);
  }
}

/// Measures the route for [key] and checks its fee; unverified (and
/// [onError] told why) when the route cannot be measured.
Future<DeliveryCheck> verifyDeliveryFee(
  DeliveryCheckKey key,
  StoreSettings settings,
  RouteDistance route, {
  void Function(Object error)? onError,
}) async {
  try {
    final meters = await route.roadMeters(settings.location, key.to);
    return checkDelivery(key.fee, settings, meters);
  } on Object catch (e) {
    onError?.call(e);
    return const DeliveryCheck.unverified();
  }
}
