import 'sales_report.dart';

/// The orders of a period, and how many could not be read.
typedef PlacedOrders = ({List<PlacedOrder> placed, int unreadable});

/// Reads placed orders for the reports (P3-08). Only staff roles (the
/// owner here) may read orders.
abstract interface class PlacedOrdersReader {
  /// One read of the orders placed (server time) in [from, to).
  Future<PlacedOrders> placedBetween(DateTime from, DateTime to);
}
