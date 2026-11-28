import 'dart:async';

import 'package:core/core.dart';
import 'package:reception/core/time/clock.dart';
import 'package:reception/features/auth/domain/staff_auth.dart';
import 'package:reception/features/history/domain/day_orders_reader.dart';
import 'package:reception/features/history/domain/order_history.dart';
import 'package:reception/features/orders/domain/delivery_check.dart';
import 'package:reception/features/orders/domain/menu_readers.dart';
import 'package:reception/features/orders/domain/new_order_alert.dart';
import 'package:reception/features/orders/domain/order_board.dart';
import 'package:reception/features/orders/domain/order_change.dart';
import 'package:reception/features/orders/domain/order_repository.dart';

/// Simple in-memory fakes of the app's seams, for tests.

class FakeClock implements Clock {
  FakeClock(this.current);

  DateTime current;

  @override
  DateTime now() => current;
}

class FakeOrderActions implements OrderActions {
  final applied = <(String, OrderChange)>[];

  /// When set, every change fails with it (a rejected write).
  Object? failWith;

  @override
  Future<void> apply(String orderId, OrderChange change) async {
    if (failWith case final e?) throw e;
    applied.add((orderId, change));
  }
}

class FakeStaffIdentity implements StaffIdentity {
  const FakeStaffIdentity([this.currentUid = 'staff-uid']);

  @override
  final String currentUid;
}

class FakeStaffAuth implements StaffAuth {
  var signOuts = 0;

  @override
  Stream<SignIn?> signIns() => const Stream.empty();

  @override
  Future<void> signIn({required String email, required String password}) async {}

  @override
  Future<void> signOut() async => signOuts++;
}

class FakeActiveOrders implements ActiveOrdersReader {
  final controller = StreamController<List<BoardOrder>>.broadcast();

  @override
  Stream<List<BoardOrder>> watchActive() => controller.stream;
}

class FakeDayOrders implements DayOrdersReader {
  FakeDayOrders(this.orders);

  final List<DayOrder> orders;
  final days = <DateTime>[];

  @override
  Stream<List<DayOrder>> watchDay(DateTime day) {
    days.add(day);
    return Stream.value(orders);
  }
}

class FakeMenuPricing implements MenuPricingReader {
  const FakeMenuPricing({this.products = const {}, this.ingredients = const {}});

  final Map<String, Product> products;
  final Map<String, Ingredient> ingredients;

  @override
  Stream<Map<String, Product>> watchProducts() => Stream.value(products);

  @override
  Stream<Map<String, Ingredient>> watchIngredients() =>
      Stream.value(ingredients);
}

class FakeStoreSettings implements StoreSettingsReader {
  const FakeStoreSettings(this.settings);

  final StoreSettings settings;

  @override
  Stream<StoreSettings> watch() => Stream.value(settings);
}

class FakeRouteDistance implements RouteDistance {
  FakeRouteDistance(this.meters);

  /// The distance returned; null makes the measurement fail.
  final int? meters;
  final asked = <(LatLng, LatLng)>[];

  @override
  Future<int> roadMeters(LatLng from, LatLng to) async {
    asked.add((from, to));
    return meters ?? (throw StateError('TEMP no route'));
  }
}

class FakeNewOrderAlert implements NewOrderAlert {
  var enables = 0;
  var plays = 0;

  @override
  Future<void> enable() async => enables++;

  @override
  Future<void> play() async => plays++;
}
