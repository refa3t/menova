import 'package:cloud_firestore/cloud_firestore.dart'
    show FieldValue, FirebaseFirestore;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/firebase/firebase_providers.dart';
import '../domain/order_change.dart';
import '../domain/order_repository.dart';

/// Writes a change's new value and appends its history entry in one update,
/// which the Firestore rules check (role, transition, entry).
class FirestoreOrderActions implements OrderActions {
  const FirestoreOrderActions(this._db);

  final FirebaseFirestore _db;

  @override
  Future<void> apply(String orderId, OrderChange change) =>
      _db.collection('orders').doc(orderId).update({
        change.field: change.value,
        'history': FieldValue.arrayUnion([change.entry.toJson()]),
      });
}

final orderActionsProvider = Provider<OrderActions>(
  (ref) => FirestoreOrderActions(ref.watch(firestoreProvider)),
);
