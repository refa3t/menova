import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:core/core.dart';

import '../../auth/domain/admin_access.dart';
import '../domain/audit_entry.dart';
import '../domain/audit_log.dart';
import '../domain/audited_change.dart';
import '../domain/audited_writer.dart';

/// The audit log collection; an entry is created in the same batch as the
/// change it records (the rules check that).
const auditCollection = 'auditLog';

/// An audit entry as the rules expect it: who, what, when (server time),
/// before and after. Shared by every Firestore writer that records one.
Json auditEntryData({
  required Granted who,
  required String action,
  required String target,
  required Json? before,
  required Json after,
}) => {
  'action': action,
  'target': target,
  'by': who.uid,
  'byEmail': ?who.email,
  'at': FieldValue.serverTimestamp(),
  'before': before,
  'after': after,
};

class FirestoreAuditedWriter implements AuditedWriter {
  FirestoreAuditedWriter(this._db);

  final FirebaseFirestore _db;

  @override
  Future<void> write({
    required Granted who,
    required String action,
    required String path,
    required Json after,
    Json? before,
    String? alsoDelete,
  }) {
    final batch = _batchOf(who, [
      AuditedChange(action: action, path: path, after: after, before: before),
    ]);
    if (alsoDelete != null) batch.delete(_db.doc(alsoDelete));
    return batch.commit();
  }

  @override
  Future<List<String>> writeAll({
    required Granted who,
    required List<AuditedChange> changes,
    void Function(int done, int total)? onProgress,
  }) => commitInChunks(
    changes,
    (chunk) => _batchOf(who, chunk).commit(),
    onProgress: onProgress,
  );

  /// Each change and its audit entry; the document points at its entry.
  WriteBatch _batchOf(Granted who, List<AuditedChange> changes) {
    final batch = _db.batch();
    for (final c in changes) {
      final audit = _db.collection(auditCollection).doc();
      batch
        ..set(
          audit,
          auditEntryData(
            who: who,
            action: c.action,
            target: c.path,
            before: c.before,
            after: c.after,
          ),
        )
        ..set(_db.doc(c.path), {...c.after, 'lastAuditId': audit.id});
    }
    return batch;
  }
}

class FirestoreAuditLogReader implements AuditLogReader {
  FirestoreAuditLogReader(this._db);

  final FirebaseFirestore _db;

  @override
  Stream<List<AuditEntry>> watchLatest({int limit = 200}) => _db
      .collection(auditCollection)
      .orderBy('at', descending: true)
      .limit(limit)
      .snapshots()
      .map(
        (s) => [
          for (final d in s.docs)
            AuditEntry.fromJson(
              d.id,
              d.data(),
              at: (d.data()['at'] as Timestamp?)?.toDate(),
            ),
        ],
      );
}
