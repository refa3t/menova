import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/data/firebase_providers.dart';
import '../../audit/data/audit_providers.dart';
import '../domain/draft.dart';
import '../domain/draft_publishing.dart';
import '../domain/draft_repository.dart';
import 'firestore_drafts.dart';

final _firestoreDraftsProvider = Provider<FirestoreDrafts>(
  (ref) => FirestoreDrafts(ref.watch(firestoreProvider)),
);

final draftReaderProvider = Provider<DraftReader>(
  (ref) => ref.watch(_firestoreDraftsProvider),
);

final draftWriterProvider = Provider<DraftWriter>(
  (ref) => ref.watch(_firestoreDraftsProvider),
);

final draftPublisherProvider = Provider<DraftPublisher>(
  (ref) => DraftPublisher(ref.watch(auditedWriterProvider)),
);

/// Every pending draft, newest first, live (P3-09).
final draftsProvider = StreamProvider<List<Draft>>(
  (ref) => ref
      .watch(draftReaderProvider)
      .watchAll()
      .map((all) => [...all]..sort(compareDraftsNewestFirst)),
);
