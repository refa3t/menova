import 'package:category_definitions/category_definitions.dart';
import 'package:core/core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/time/clock.dart';
import '../../auth/data/firebase_staff_auth.dart';
import '../data/firestore_menu_readers.dart';
import '../data/firestore_order_actions.dart';
import '../data/firestore_order_reader.dart';
import '../data/osrm_route_distance.dart';
import '../domain/delivery_check.dart';
import '../domain/order_board.dart';
import '../domain/order_commands.dart';
import '../domain/order_verification.dart';

/// Live active orders with their server creation time (P1-F02).
final boardOrdersProvider = StreamProvider<List<BoardOrder>>(
  (ref) => ref.watch(activeOrdersReaderProvider).watchActive(),
);

/// One order by id, any status (a completed or cancelled one too, from
/// the history), live. Null while missing or unreadable.
final ticketOrderProvider = StreamProvider.autoDispose.family<Order?, String>(
  (ref, id) => ref.watch(orderReaderProvider).watchOrder(id),
);

/// Status and payment changes, authored by the signed-in staff member.
final orderCommandsProvider = Provider<OrderCommands>(
  (ref) => OrderCommands(
    actions: ref.watch(orderActionsProvider),
    staff: ref.watch(staffIdentityProvider),
    clock: ref.watch(clockProvider),
  ),
);

final _productsProvider = StreamProvider<Map<String, Product>>(
  (ref) => ref.watch(menuPricingReaderProvider).watchProducts(),
);

final _ingredientsProvider = StreamProvider<Map<String, Ingredient>>(
  (ref) => ref.watch(menuPricingReaderProvider).watchIngredients(),
);

/// Current products and ingredients (live) plus the bundled definitions,
/// for re-pricing orders on the board. Null until both have loaded.
final pricingDataProvider = Provider<PricingData?>((ref) {
  final products = ref.watch(_productsProvider).value;
  final ingredients = ref.watch(_ingredientsProvider).value;
  if (products == null || ingredients == null) return null;
  return PricingData(
    definitions: loadBundledDefinitions().definitions,
    products: products,
    ingredients: ingredients,
  );
});

final _storeSettingsProvider = StreamProvider<StoreSettings>(
  (ref) => ref.watch(storeSettingsReaderProvider).watch(),
);

/// One re-measure per delivery order (keyed by what the fee depends on, so
/// status changes do not call the routing service again).
final deliveryCheckProvider =
    FutureProvider.family<DeliveryCheck, DeliveryCheckKey>((ref, key) async {
      final settings = await ref.watch(_storeSettingsProvider.future);
      return verifyDeliveryFee(
        key,
        settings,
        ref.watch(routeDistanceProvider),
        onError: (e) => debugPrint('delivery check failed: $e'),
      );
    });
