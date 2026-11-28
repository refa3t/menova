import 'package:core/core.dart';

import '../domain/delivery_services.dart';

/// Non-web builds (tests): no geolocation.
class BrowserGeoLocator implements GeoLocator {
  const BrowserGeoLocator();

  @override
  Future<LatLng> current() async => throw const LocationUnavailable();
}
