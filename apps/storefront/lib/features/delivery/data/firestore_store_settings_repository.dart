import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:core/core.dart';

import '../domain/delivery_services.dart';

/// Reads `settings/store` (public), always from the server.
class FirestoreStoreSettingsRepository implements StoreSettingsRepository {
  const FirestoreStoreSettingsRepository(this._db);

  final FirebaseFirestore _db;

  @override
  Future<StoreSettings> load() async {
    final doc = await _db
        .doc('settings/store')
        .get(const GetOptions(source: Source.server));
    final data = doc.data();
    if (data == null) throw StateError('settings/store is missing');
    return StoreSettings.fromJson(data);
  }
}
