import 'package:core/core.dart';

/// Current products and ingredients, live, for re-pricing orders.
abstract interface class MenuPricingReader {
  Stream<Map<String, Product>> watchProducts();
  Stream<Map<String, Ingredient>> watchIngredients();
}

/// The store's location and delivery rules (`settings/store`), live.
abstract interface class StoreSettingsReader {
  Stream<StoreSettings> watch();
}
