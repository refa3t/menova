import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:core/core.dart';

import '../domain/menu.dart';
import '../domain/menu_repository.dart';
import 'bundled_definitions.dart';

/// Reads the public menu from Firestore. Firestore's local persistence serves
/// the last menu from cache when the connection is weak or offline.
class FirestoreMenuRepository implements MenuRepository {
  const FirestoreMenuRepository(this._db);

  final FirebaseFirestore _db;

  @override
  Future<MenuSource> loadSource({bool fromServer = false}) async {
    final options = GetOptions(
      source: fromServer ? Source.server : Source.serverAndCache,
    );
    final results = await Future.wait([
      _db.collection('categoryContent').get(options),
      _db.collection('products').get(options),
      _db.collection('ingredients').get(options),
      _db.collection('assets').get(options),
    ]);
    List<T> parse<T>(
      QuerySnapshot<Map<String, dynamic>> s,
      T Function(Map<String, dynamic>) f,
    ) => [for (final d in s.docs) f(d.data())];

    return MenuSource(
      definitions: bundledDefinitions(),
      contents: parse(results[0], CategoryContent.fromJson),
      products: parse(results[1], Product.fromJson),
      ingredients: parse(results[2], Ingredient.fromJson),
      assets: parse(results[3], Asset.fromJson),
    );
  }
}
