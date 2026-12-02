import 'audit_entry.dart';

/// Reads the audit log (P3-07). Read-only: nobody edits or deletes an entry,
/// and only the owner may read them.
abstract interface class AuditLogReader {
  /// The latest [limit] entries, newest first, live.
  Stream<List<AuditEntry>> watchLatest({int limit = 200});
}
