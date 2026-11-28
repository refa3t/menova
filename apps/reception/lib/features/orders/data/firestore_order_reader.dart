import 'package:cloud_firestore/cloud_firestore.dart' show FirebaseFirestore;
import 'package:core/core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/firebase/firebase_providers.dart';
import '../domain/order_alerts.dart';
import '../domain/order_board.dart';
import '../domain/order_repository.dart';
import 'order_documents.dart';

/// Orders read from Firestore. Staff roles may read orders (firestore.rules).
class FirestoreOrderReader implements ActiveOrdersReader, OrderReader {
  const FirestoreOrderReader(this._db);

  final FirebaseFirestore _db;

  /// The latest 100 orders, active ones kept. Filtering by status happens
  /// here so no composite index is needed (P1-F02).
  @override
  Stream<List<BoardOrder>> watchActive() => _db
      .collection('orders')
      .orderBy('createdAt', descending: true)
      .limit(100)
      .snapshots()
      .map(
        (s) => [
          for (final d in s.docs)
            if (Order.fromJson(d.data()) case final o
                when activeStatuses.contains(o.status))
              BoardOrder.of(o, serverCreatedAt: serverCreatedAtOf(d.data())),
        ],
      );

  @override
  Stream<Order?> watchOrder(String id) =>
      _db.collection('orders').doc(id).snapshots().map((d) {
        final data = d.data();
        if (data == null) return null;
        try {
          return Order.fromJson(data);
        } on Object {
          return null;
        }
      });
}

final activeOrdersReaderProvider = Provider<ActiveOrdersReader>(
  (ref) => FirestoreOrderReader(ref.watch(firestoreProvider)),
);

final orderReaderProvider = Provider<OrderReader>(
  (ref) => FirestoreOrderReader(ref.watch(firestoreProvider)),
);
