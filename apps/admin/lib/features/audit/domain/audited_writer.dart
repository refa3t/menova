import 'package:core/core.dart';

import '../../auth/domain/admin_access.dart';
import 'audited_change.dart';

/// Every admin change is one atomic write: the document and its audit entry
/// (P3-07: who, what, when, before and after). Firestore rules refuse a
/// change without its entry, and the entry can never be edited or deleted.
abstract interface class AuditedWriter {
  /// Replaces the document at [path] with [after], with its audit entry.
  /// [alsoDelete] goes in the same write (the draft a publish applies).
  Future<void> write({
    required Granted who,
    required String action,
    required String path,
    required Json after,
    Json? before,
    String? alsoDelete,
  });

  /// Applies [changes], each with its own audit entry, in batches (see
  /// [commitInChunks]). Returns the paths that could not be saved.
  Future<List<String>> writeAll({
    required Granted who,
    required List<AuditedChange> changes,
    void Function(int done, int total)? onProgress,
  });
}

extension AuditedWriterChanges on AuditedWriter {
  /// [AuditedWriter.write] of one [change].
  Future<void> apply(Granted who, AuditedChange change, {String? alsoDelete}) =>
      write(
        who: who,
        action: change.action,
        path: change.path,
        before: change.before,
        after: change.after,
        alsoDelete: alsoDelete,
      );
}
