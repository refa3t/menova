import 'dart:convert';

import 'package:core/core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;

import '../domain/delivery_check.dart';

/// Road distance from OSRM (free, no API key; the same service the
/// storefront prices with).
class OsrmRouteDistance implements RouteDistance {
  OsrmRouteDistance(this._client);

  final http.Client _client;

  static const _timeout = Duration(seconds: 12);

  @override
  Future<int> roadMeters(LatLng from, LatLng to) async {
    final uri = Uri.parse(
      'https://router.project-osrm.org/route/v1/driving/'
      '${from.lng},${from.lat};${to.lng},${to.lat}?overview=false',
    );
    final res = await _client.get(uri).timeout(_timeout);
    final body = jsonDecode(res.body) as Map<String, dynamic>;
    final routes = body['routes'] as List?;
    if (res.statusCode != 200 ||
        body['code'] != 'Ok' ||
        routes == null ||
        routes.isEmpty) {
      throw StateError('OSRM ${res.statusCode} ${body['code']}');
    }
    return ((routes.first as Map)['distance'] as num).round();
  }
}

final routeDistanceProvider = Provider<RouteDistance>((ref) {
  final client = http.Client();
  ref.onDispose(client.close);
  return OsrmRouteDistance(client);
});
