import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/delivery_services.dart';

/// The guest's position; provided by `main` (browser geolocation).
final geoLocatorProvider = Provider<GeoLocator>(
  (ref) => throw UnimplementedError('Provided by main()'),
);

/// Road distances; provided by `main` (OSRM).
final routeServiceProvider = Provider<RouteService>(
  (ref) => throw UnimplementedError('Provided by main()'),
);

/// The store's delivery rules; provided by `main` (Firestore).
final storeSettingsRepositoryProvider = Provider<StoreSettingsRepository>(
  (ref) => throw UnimplementedError('Provided by main()'),
);
