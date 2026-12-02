import 'package:core/core.dart';

import 'pricing.dart';

/// Delivery fee for a road distance (owner rules, P0-05): every started
/// kilometer costs [DeliverySettings.perKm], never below
/// [DeliverySettings.minFee]. Throws `PricingException('outOfRange')`
/// beyond [DeliverySettings.maxDistanceMeters]. Added after the items
/// total (CLAUDE.md 5.1). Must match `deliveryFeeOk` in firestore.rules.
Piasters deliveryFee(int distanceMeters, DeliverySettings settings) {
  if (distanceMeters < 0) throw const PricingException('badDistance');
  if (distanceMeters > settings.maxDistanceMeters) {
    throw const PricingException('outOfRange');
  }
  final km = (distanceMeters + 999) ~/ 1000;
  final fee = km * settings.perKm;
  return fee < settings.minFee ? settings.minFee : fee;
}
