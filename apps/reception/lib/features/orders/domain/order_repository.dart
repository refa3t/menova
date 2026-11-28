import 'package:core/core.dart';

import 'order_board.dart';
import 'order_change.dart';

/// The live board's orders: active ones with their server creation time.
abstract interface class ActiveOrdersReader {
  Stream<List<BoardOrder>> watchActive();
}

/// One order by id in any status, live; null while missing or unreadable.
abstract interface class OrderReader {
  Stream<Order?> watchOrder(String id);
}

/// Staff changes to an order (P1-F04, P1-F05). Each change is written with
/// its change-log entry; Firestore rules check the role, the transition and
/// the entry.
abstract interface class OrderActions {
  Future<void> apply(String orderId, OrderChange change);
}
