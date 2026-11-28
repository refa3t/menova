import 'package:cloud_firestore/cloud_firestore.dart' show FirebaseFirestore;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/firebase/firebase_providers.dart';
import '../domain/staff_auth.dart';

/// Staff records kept by the owner in `staff/{lowercased email}`.
class FirestoreStaffRecords implements StaffRecordReader {
  const FirestoreStaffRecords(this._db);

  final FirebaseFirestore _db;

  @override
  Stream<Object?> watchRole(String recordId) =>
      _db.doc('staff/$recordId').snapshots().map((d) => d.data()?['role']);
}

final staffRecordReaderProvider = Provider<StaffRecordReader>(
  (ref) => FirestoreStaffRecords(ref.watch(firestoreProvider)),
);
