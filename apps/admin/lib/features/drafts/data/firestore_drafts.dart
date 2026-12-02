import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:core/core.dart';

import '../../auth/domain/admin_access.dart';
import '../domain/draft.dart';
import '../domain/draft_repository.dart';

/// Drafts in `drafts/{draftIdFor(target)}`: admins only, one per record.
class FirestoreDrafts implements DraftReader, DraftWriter {
  FirestoreDrafts(this._db);

  static const collection = 'drafts';

  final FirebaseFirestore _db;

  DocumentReference<Json> _doc(String id) => _db.collection(collection).doc(id);

  @override
  Stream<List<Draft>> watchAll() => _db
      .collection(collection)
      .snapshots()
      .map(
        (s) => [
          for (final d in s.docs)
            ?Draft.tryParse(
              d.data(),
              at: (d.data()['at'] as Timestamp?)?.toDate(),
            ),
        ],
      );

  @override
  Future<void> save({
    required Granted who,
    required DraftKind kind,
    required String target,
    required Json? live,
    required Json edited,
  }) {
    final ref = _doc(draftIdFor(target));
    final diff = diffRecord(live, edited);
    if (diff.changes.isEmpty) return ref.delete();
    return ref.set({
      'target': target,
      'kind': kind.name,
      'isNew': live == null,
      'changes': diff.changes,
      'base': diff.base,
      'by': who.uid,
      'byEmail': ?who.email,
      'at': FieldValue.serverTimestamp(),
    });
  }

  @override
  Future<void> discard(Draft draft) => _doc(draft.id).delete();
}
