import 'package:core/core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reception/core/strings/app_strings.dart';
import 'package:reception/core/time/clock.dart';
import 'package:reception/features/auth/data/firebase_staff_auth.dart';
import 'package:reception/features/orders/data/firestore_menu_readers.dart';
import 'package:reception/features/orders/data/firestore_order_reader.dart';
import 'package:reception/features/orders/data/new_order_sound.dart';
import 'package:reception/features/orders/data/osrm_route_distance.dart';
import 'package:reception/features/orders/domain/new_order_tracker.dart';
import 'package:reception/features/orders/domain/order_board.dart';
import 'package:reception/features/orders/presentation/orders_screen.dart';

import 'delivery_check_test.dart' show settings;
import 'fakes.dart';
import 'order_logic_test.dart' show data;
import 'orders_test.dart' show order;

final t0 = DateTime.utc(2026, 1, 1, 12);

BoardOrder entry(String id) => BoardOrder(
  order(id, OrderStatus.newOrder),
  placedAt: t0.subtract(const Duration(minutes: 3)),
);

void main() {
  test('the tracker rings only for new orders after the first snapshot', () {
    final tracker = NewOrderTracker();
    final a = order('a', OrderStatus.newOrder);
    final b = order('b', OrderStatus.newOrder);
    final c = order('c', OrderStatus.accepted);
    expect(tracker.arrived([a]), isEmpty);
    expect(tracker.arrived([a, b, c]), {'b'});
    expect(tracker.arrived([a, b, c]), isEmpty);
  });

  testWidgets('a new order rings once sound is on, and opens on tap', (
    tester,
  ) async {
    // Wide enough for the test font's header on four columns.
    tester.view.physicalSize = const Size(2000, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final orders = FakeActiveOrders();
    final alert = FakeNewOrderAlert();
    final auth = FakeStaffAuth();
    final pricing = data();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          activeOrdersReaderProvider.overrideWithValue(orders),
          menuPricingReaderProvider.overrideWithValue(
            FakeMenuPricing(
              products: pricing.products,
              ingredients: pricing.ingredients,
            ),
          ),
          storeSettingsReaderProvider.overrideWithValue(
            const FakeStoreSettings(settings),
          ),
          routeDistanceProvider.overrideWithValue(FakeRouteDistance(4300)),
          newOrderAlertProvider.overrideWithValue(alert),
          staffAuthProvider.overrideWithValue(auth),
          clockProvider.overrideWithValue(FakeClock(t0)),
        ],
        child: const MaterialApp(home: OrdersScreen()),
      ),
    );
    orders.controller.add([entry('req-aaaa0001')]);
    await tester.pump();
    expect(find.text(AppStrings.reference('req-aaaa0001')), findsOneWidget);
    expect(find.text(AppStrings.minutesWaited(3)), findsOneWidget);
    // The fixture prices correctly with the current menu: no warning.
    expect(find.textContaining('السعر لا يطابق'), findsNothing);

    await tester.tap(find.text(AppStrings.enableSound));
    await tester.pump();
    expect(alert.enables, 1);
    expect(alert.plays, 0, reason: 'the first snapshot does not ring');

    orders.controller.add([entry('req-aaaa0001'), entry('req-bbbb0002')]);
    await tester.pump();
    expect(alert.plays, 1);

    expect(find.text(AppStrings.hideDetails), findsNothing);
    await tester.tap(find.text(AppStrings.reference('req-bbbb0002')));
    await tester.pump();
    expect(find.text(AppStrings.hideDetails), findsOneWidget);

    await tester.tap(find.text(AppStrings.signOut));
    expect(auth.signOuts, 1);

    // Unmount so the board's clock timer is cancelled.
    await tester.pumpWidget(const SizedBox());
  });
}
