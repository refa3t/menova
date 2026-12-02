import 'package:core/core.dart';

import '../../auth/domain/admin_access.dart';
import 'draft.dart';

/// Pending drafts, live (P3-09).
abstract interface class DraftReader {
  /// Every draft that reads, in no particular order.
  Stream<List<Draft>> watchAll();
}

/// Saves and drops drafts. Publishing one goes through the audited writer,
/// which drops the draft in the same write.
abstract interface class DraftWriter {
  /// Saves [edited] as the draft of [target], or drops the draft when it
  /// matches the live record ([live] null for a new record).
  Future<void> save({
    required Granted who,
    required DraftKind kind,
    required String target,
    required Json? live,
    required Json edited,
  });

  Future<void> discard(Draft draft);
}
