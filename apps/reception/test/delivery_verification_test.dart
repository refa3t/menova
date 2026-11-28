import 'dart:convert';

import 'package:core/core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:reception/features/orders/data/osrm_route_distance.dart';
import 'package:reception/features/orders/domain/delivery_check.dart';
import 'package:reception/features/orders/domain/order_verification.dart';

import 'delivery_check_test.dart' show deliveryOrder, settings;
import 'fakes.dart';
import 'orders_test.dart' show order;

void main() {
  group('deliveryCheckKey', () {
    test('a delivery with a location is keyed by id, place and fee', () {
      final key = deliveryCheckKey(deliveryOrder(fee: 3000))!;
      expect(key.id, 'd1');
      expect(key.to, const LatLng(30.46, 31.18));
      expect(key.fee, 3000);
    });

    test('no key without a location', () {
      expect(deliveryCheckKey(order('o', OrderStatus.newOrder)), isNull);
    });
  });

  group('verifyDeliveryFee', () {
    final key = deliveryCheckKey(deliveryOrder(fee: 3000))!;

    test('measures from the store to the guest and checks the fee', () async {
      final route = FakeRouteDistance(4300);
      final c = await verifyDeliveryFee(key, settings, route);
      expect(c.result, DeliveryCheckResult.matches);
      expect(route.asked, [(settings.location, key.to)]);
    });

    test('a failed measurement is unverified and reported', () async {
      final errors = <Object>[];
      final c = await verifyDeliveryFee(
        key,
        settings,
        FakeRouteDistance(null),
        onError: errors.add,
      );
      expect(c.result, DeliveryCheckResult.unverified);
      expect(errors, hasLength(1));
    });
  });

  group('OSRM', () {
    const from = LatLng(30.1, 31.2);
    const to = LatLng(30.3, 31.4);

    test('asks for the driving route and rounds its distance', () async {
      late Uri asked;
      final osrm = OsrmRouteDistance(
        MockClient((req) async {
          asked = req.url;
          return http.Response(
            jsonEncode({
              'code': 'Ok',
              'routes': [
                {'distance': 4321.6},
              ],
            }),
            200,
          );
        }),
      );
      expect(await osrm.roadMeters(from, to), 4322);
      expect(asked.host, 'router.project-osrm.org');
      expect(asked.path, '/route/v1/driving/31.2,30.1;31.4,30.3');
      expect(asked.queryParameters, {'overview': 'false'});
    });

    test('no route or an error status throws', () async {
      for (final (status, body) in [
        (200, {'code': 'NoRoute', 'routes': <Object>[]}),
        (200, {'code': 'Ok', 'routes': <Object>[]}),
        (429, {'code': 'Ok'}),
      ]) {
        final osrm = OsrmRouteDistance(
          MockClient((_) async => http.Response(jsonEncode(body), status)),
        );
        await expectLater(osrm.roadMeters(from, to), throwsStateError);
      }
    });
  });

  test('a card needs review on a price or a delivery-fee mismatch only', () {
    const ok = OrderVerification(computedTotal: 100, issues: []);
    const bad = OrderVerification(computedTotal: 90, issues: ['x']);
    const far = DeliveryCheck(DeliveryCheckResult.mismatch, roadMeters: 1);
    const unknown = DeliveryCheck.unverified();
    expect(needsReview(null, null), isFalse);
    expect(needsReview(ok, unknown), isFalse);
    expect(needsReview(bad, null), isTrue);
    expect(needsReview(ok, far), isTrue);
  });
}
