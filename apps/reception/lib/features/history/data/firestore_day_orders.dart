import 'package:cloud_firestore/cloud_firestore.dart'
    show FirebaseFirestore, Timestamp;
import 'package:core/core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/firebase/firebase_providers.dart';
import '../../orders/data/order_documents.dart';
import '../domain/day_orders_reader.dart';
import '../domain/order_history.dart';

/// A day's orders from Firestore. A range and an order on the one field
/// `serverCreatedAt` need no composite index. Staff roles may read orders
/// (firestore.rules).
class FirestoreDayOrders implements DayOrdersReader {
  const FirestoreDayOrders(this._db);

  final FirebaseFirestore _db;

  @override
  Stream<List<DayOrder>> watchDay(DateTime day) {
    final range = dayRange(day);
    return _db
        .collection('orders')
        .where(
          'serverCreatedAt',
          isGreaterThanOrEqualTo: Timestamp.fromDate(range.from),
        )
        .where('serverCreatedAt', isLessThan: Timestamp.fromDate(range.to))
        .orderBy('serverCreatedAt', descending: true)
        .snapshots()
        .map((s) => [for (final d in s.docs) ?_read(d.data())]);
  }

  /// An order the history can show, or null for a document it cannot read.
  static DayOrder? _read(Map<String, dynamic> data) {
    final at = serverCreatedAtOf(data);
    if (at == null) return null;
    try {
      return DayOrder(Order.fromJson(data), at);
    } on Object {
      return null;
    }
  }
}

final dayOrdersReaderProvider = Provider<DayOrdersReader>(
  (ref) => FirestoreDayOrders(ref.watch(firestoreProvider)),
);
