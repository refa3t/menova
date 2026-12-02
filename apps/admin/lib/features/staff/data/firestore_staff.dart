import 'package:cloud_firestore/cloud_firestore.dart';

import '../../audit/data/firestore_audit.dart';
import '../../auth/domain/admin_access.dart';
import '../domain/staff_member.dart';
import '../domain/staff_repository.dart';

/// Staff records in `staff/{lowercased email}`. The record is not the
/// audited «after» (it carries who set it and when), so it is written here
/// with its own audit entry rather than through the audited writer.
class FirestoreStaff implements StaffRepository, StaffRoleLookup {
  FirestoreStaff(this._db);

  static const collection = 'staff';

  final FirebaseFirestore _db;

  @override
  Stream<List<StaffMember>> watch() => _db
      .collection(collection)
      .snapshots()
      .map(
        (q) => [
          for (final d in q.docs)
            StaffMember.fromJson(
              d.id,
              d.data(),
              addedAt: (d.data()['addedAt'] as Timestamp?)?.toDate(),
            ),
        ]..sort((a, b) => a.email.compareTo(b.email)),
      );

  @override
  Stream<Object?> watchRole(String email) => _db
      .doc('$collection/${staffRecordId(email)}')
      .snapshots()
      .map((d) => d.data()?['role']);

  @override
  Future<void> save({
    required Granted who,
    required String email,
    required String role,
    StaffMember? before,
  }) {
    final id = staffRecordId(email);
    final audit = _db.collection(auditCollection).doc();
    return (_db.batch()
          ..set(
            audit,
            auditEntryData(
              who: who,
              action: 'saveStaff',
              target: '$collection/$id',
              before: before == null ? null : {'role': before.role},
              after: {'role': role},
            ),
          )
          ..set(_db.doc('$collection/$id'), {
            'role': role,
            'addedBy': who.uid,
            'addedByEmail': ?who.email,
            'addedAt': FieldValue.serverTimestamp(),
            'lastAuditId': audit.id,
          }))
        .commit();
  }

  @override
  Future<void> remove({required Granted who, required StaffMember member}) {
    return (_db.batch()
          ..set(
            _db.doc('$auditCollection/${member.removalAuditId}'),
            auditEntryData(
              who: who,
              action: 'removeStaff',
              target: '$collection/${member.email}',
              before: {'role': member.role},
              after: <String, Object?>{},
            ),
          )
          ..delete(_db.doc('$collection/${member.email}')))
        .commit();
  }
}
