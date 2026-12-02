import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/data/firebase_providers.dart';
import '../domain/audit_entry.dart';
import '../domain/audit_log.dart';
import '../domain/audited_writer.dart';
import 'firestore_audit.dart';

/// The one way the admin writes: every change with its audit entry.
final auditedWriterProvider = Provider<AuditedWriter>(
  (ref) => FirestoreAuditedWriter(ref.watch(firestoreProvider)),
);

final auditLogReaderProvider = Provider<AuditLogReader>(
  (ref) => FirestoreAuditLogReader(ref.watch(firestoreProvider)),
);

/// The latest admin changes, newest first (P3-07).
final auditProvider = StreamProvider<List<AuditEntry>>(
  (ref) => ref.watch(auditLogReaderProvider).watchLatest(),
);
