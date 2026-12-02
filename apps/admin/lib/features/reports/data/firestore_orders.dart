import 'package:cloud_firestore/cloud_firestore.dart'
    show FirebaseFirestore, Timestamp;
import 'package:core/core.dart';

import '../domain/placed_orders_reader.dart';
import '../domain/sales_report.dart';

class FirestorePlacedOrdersReader implements PlacedOrdersReader {
  FirestorePlacedOrdersReader(this._db);

  final FirebaseFirestore _db;

  @override
  Future<PlacedOrders> placedBetween(DateTime from, DateTime to) async {
    final snap = await _db
        .collection('orders')
        .where(
          'serverCreatedAt',
          isGreaterThanOrEqualTo: Timestamp.fromDate(from),
        )
        .where('serverCreatedAt', isLessThan: Timestamp.fromDate(to))
        .get();
    final placed = <PlacedOrder>[];
    var unreadable = 0;
    for (final d in snap.docs) {
      try {
        final at = (d.data()['serverCreatedAt'] as Timestamp).toDate();
        placed.add(PlacedOrder(Order.fromJson(d.data()), at));
      } on Object {
        unreadable++;
      }
    }
    return (placed: placed, unreadable: unreadable);
  }
}
