import 'package:core/core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/order_tracker.dart';

/// Where orders are followed; provided by `main` (Firestore).
final orderTrackerProvider = Provider<OrderTracker>(
  (ref) => throw UnimplementedError('Provided by main()'),
);

/// The guest's order, live (P1-E09).
final orderProvider = StreamProvider.autoDispose.family<Order?, String>(
  (ref, id) => ref.watch(orderTrackerProvider).watch(id),
);
