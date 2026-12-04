// The order page follows the live order (P1-E09).
import 'dart:async';

import 'package:core/core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:storefront/core/storage/storage_providers.dart';
import 'package:storefront/core/strings/app_strings.dart';
import 'package:storefront/features/order/domain/order_tracker.dart';
import 'package:storefront/features/order/presentation/order_providers.dart';
import 'package:storefront/features/order/presentation/order_screen.dart';

import '../helpers/fakes.dart';
import 'order_status_view_test.dart' show order;

class FakeTracker implements OrderTracker {
  final controller = StreamController<Order?>.broadcast();
  final watched = <String>[];

  @override
  Stream<Order?> watch(String id) {
    watched.add(id);
    return controller.stream;
  }
}

void main() {
  testWidgets('shows the order as it changes, or that it is missing', (
    tester,
  ) async {
    final tracker = FakeTracker();
    addTearDown(tracker.controller.close);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          orderTrackerProvider.overrideWithValue(tracker),
          keyValueStoreProvider.overrideWithValue(InMemoryKeyValueStore()),
        ],
        child: const MaterialApp(home: OrderScreen(orderId: 'req-1')),
      ),
    );
    expect(tracker.watched, ['req-1']);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);

    tracker.controller.add(null);
    await tester.pump();
    expect(find.text(AppStrings.orderNotFound), findsOneWidget);

    tracker.controller.add(
      order(OrderStatus.accepted, PaymentStatus.unpaid, Fulfillment.pickup),
    );
    await tester.pump();
    expect(
      find.text(AppStrings.orderStatus(OrderStatus.accepted)),
      findsWidgets,
    );
  });
}
