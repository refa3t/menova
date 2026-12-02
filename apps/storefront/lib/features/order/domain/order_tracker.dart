import 'package:core/core.dart';

/// Follows one order as the reception moves it along.
abstract interface class OrderTracker {
  /// The order with [id], live; null while it does not exist (or is not
  /// the guest's to read).
  Stream<Order?> watch(String id);
}
