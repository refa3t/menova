import 'package:cloud_firestore/cloud_firestore.dart' show FirebaseFirestore;
import 'package:core/core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/firebase/firebase_providers.dart';
import '../domain/menu_readers.dart';

/// Products and ingredients from Firestore (public reads).
class FirestoreMenuPricingReader implements MenuPricingReader {
  const FirestoreMenuPricingReader(this._db);

  final FirebaseFirestore _db;

  @override
  Stream<Map<String, Product>> watchProducts() => _db
      .collection('products')
      .snapshots()
      .map((s) => {for (final d in s.docs) d.id: Product.fromJson(d.data())});

  @override
  Stream<Map<String, Ingredient>> watchIngredients() => _db
      .collection('ingredients')
      .snapshots()
      .map(
        (s) => {for (final d in s.docs) d.id: Ingredient.fromJson(d.data())},
      );
}

/// The `settings/store` document.
class FirestoreStoreSettingsReader implements StoreSettingsReader {
  const FirestoreStoreSettingsReader(this._db);

  final FirebaseFirestore _db;

  @override
  Stream<StoreSettings> watch() => _db
      .doc('settings/store')
      .snapshots()
      .map((d) => StoreSettings.fromJson(d.data()!));
}

final menuPricingReaderProvider = Provider<MenuPricingReader>(
  (ref) => FirestoreMenuPricingReader(ref.watch(firestoreProvider)),
);

final storeSettingsReaderProvider = Provider<StoreSettingsReader>(
  (ref) => FirestoreStoreSettingsReader(ref.watch(firestoreProvider)),
);
