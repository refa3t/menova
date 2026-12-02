import 'package:core/core.dart';

/// The device's current position.
abstract interface class GeoLocator {
  /// Throws [LocationDenied] or [LocationUnavailable].
  Future<LatLng> current();
}

class LocationDenied implements Exception {
  const LocationDenied();
}

class LocationUnavailable implements Exception {
  const LocationUnavailable();
}

/// Road distance between two points.
abstract interface class RouteService {
  /// Driving distance in meters. Throws on any failure.
  Future<int> roadMeters(LatLng from, LatLng to);
}

/// The store's location and delivery rules (`settings/store`).
abstract interface class StoreSettingsRepository {
  /// Always fresh from the server: the order rules check the delivery fee
  /// against the current settings. Throws when they cannot be read.
  Future<StoreSettings> load();
}
