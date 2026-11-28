import 'package:cloud_firestore/cloud_firestore.dart' show FirebaseFirestore;
import 'package:core/core.dart';

import '../domain/order_tracker.dart';

/// The live order document. Readable only by its guest (rules:
/// `customerUid`, from Anonymous Auth).
class FirestoreOrderTracker implements OrderTracker {
  const FirestoreOrderTracker(this._db);

  final FirebaseFirestore _db;

  @override
  Stream<Order?> watch(String id) => _db
      .doc('orders/$id')
      .snapshots()
      .map((s) => s.exists ? Order.fromJson(s.data()!) : null);
}
