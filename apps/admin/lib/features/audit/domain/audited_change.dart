import 'package:core/core.dart';

/// One audited write: [after] replaces the document at [path] and an audit
/// entry (who, what, when, [before] and [after]) goes in the same batch.
class AuditedChange {
  const AuditedChange({
    required this.action,
    required this.path,
    required this.after,
    this.before,
  });

  final String action;
  final String path;
  final Json after;
  final Json? before;
}

/// Firestore rules may read at most 20 documents per batched write, and
/// each audited write reads its audit entry (the emulator accepts 20 such
/// writes per batch and refuses 21). Ten per batch (20 writes with their
/// entries) leaves room, far below the 500-writes limit.
const maxChangesPerBatch = 10;

/// [items] split into runs of at most [size], in order.
List<List<T>> chunked<T>(List<T> items, [int size = maxChangesPerBatch]) {
  assert(size > 0, 'a chunk holds at least one item');
  return [
    for (var i = 0; i < items.length; i += size)
      items.sublist(i, i + size > items.length ? items.length : i + size),
  ];
}

/// Commits [changes] in runs of [maxChangesPerBatch] through [commit] (one
/// atomic batch per call). A run that fails is retried one change at a
/// time, so one bad record does not stop the rest. [onProgress] gets the
/// count of changes handled so far. Returns the paths that failed.
Future<List<String>> commitInChunks(
  List<AuditedChange> changes,
  Future<void> Function(List<AuditedChange> batch) commit, {
  void Function(int done, int total)? onProgress,
}) async {
  final failed = <String>[];
  var done = 0;
  for (final chunk in chunked(changes)) {
    try {
      await commit(chunk);
    } on Object {
      for (final c in chunk) {
        try {
          await commit([c]);
        } on Object {
          failed.add(c.path);
        }
      }
    }
    done += chunk.length;
    onProgress?.call(done, changes.length);
  }
  return failed;
}
