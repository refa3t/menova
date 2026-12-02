import 'package:core/core.dart';

/// The live menu records the admin manages (read side). Every change goes
/// through the audited writer instead, so screens that only list records
/// depend on this alone. Order is not part of the contract: the providers
/// sort for display.
abstract interface class CatalogReader {
  /// Every product, available or not.
  Stream<List<Product>> watchProducts();

  /// Every ingredient by id.
  Stream<Map<String, Ingredient>> watchIngredients();

  /// Every asset by id (images to pick from).
  Stream<Map<String, Asset>> watchAssets();

  /// Admin-owned category visibility and order.
  Stream<List<CategoryContent>> watchCategoryContent();
}

/// The store location, delivery pricing and end of the business day
/// (`settings/store`), or null before it is first seeded.
abstract interface class StoreSettingsReader {
  Stream<StoreSettings?> watch();
}
