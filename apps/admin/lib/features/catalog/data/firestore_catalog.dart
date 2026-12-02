import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:core/core.dart';

import '../domain/catalog_reader.dart';
import '../domain/store_settings_form.dart';

class FirestoreCatalogReader implements CatalogReader {
  FirestoreCatalogReader(this._db);

  final FirebaseFirestore _db;

  Stream<QuerySnapshot<Json>> _all(String collection) =>
      _db.collection(collection).snapshots();

  @override
  Stream<List<Product>> watchProducts() => _all(
    'products',
  ).map((s) => [for (final d in s.docs) Product.fromJson(d.data())]);

  @override
  Stream<Map<String, Ingredient>> watchIngredients() => _all(
    'ingredients',
  ).map((s) => {for (final d in s.docs) d.id: Ingredient.fromJson(d.data())});

  @override
  Stream<Map<String, Asset>> watchAssets() => _all(
    'assets',
  ).map((s) => {for (final d in s.docs) d.id: Asset.fromJson(d.data())});

  @override
  Stream<List<CategoryContent>> watchCategoryContent() => _all(
    'categoryContent',
  ).map((s) => [for (final d in s.docs) CategoryContent.fromJson(d.data())]);
}

class FirestoreStoreSettingsReader implements StoreSettingsReader {
  FirestoreStoreSettingsReader(this._db);

  final FirebaseFirestore _db;

  @override
  Stream<StoreSettings?> watch() => _db
      .doc(storeSettingsPath)
      .snapshots()
      .map((d) => d.data() == null ? null : StoreSettings.fromJson(d.data()!));
}
