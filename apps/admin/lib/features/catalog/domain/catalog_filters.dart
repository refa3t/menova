import 'package:core/core.dart';

/// List order of products: by category, then by display order.
int compareProductsForList(Product a, Product b) => a.categoryId == b.categoryId
    ? a.displayOrder.compareTo(b.displayOrder)
    : a.categoryId.compareTo(b.categoryId);

/// The Arabic names of the categories whose definition allows ingredient
/// [ingredientId].
List<String> categoriesUsing(
  Iterable<CategoryDefinition> definitions,
  String ingredientId,
) => [
  for (final d in definitions)
    if (d.allowedIngredientIds.contains(ingredientId)) d.names['ar'] ?? d.name,
];

/// Status filter of the products and ingredients lists.
enum StatusFilter { all, available, stopped, drafted }

/// Whether a record passes [status]; [isAvailable] is its availability now
/// (`isAvailableAt`: a record stopped until a time counts as stopped) and
/// [drafted] says it has a pending draft.
bool matchesStatus(
  StatusFilter status, {
  required bool isAvailable,
  required bool drafted,
}) => switch (status) {
  StatusFilter.all => true,
  StatusFilter.available => isAvailable,
  StatusFilter.stopped => !isAvailable,
  StatusFilter.drafted => drafted,
};

/// Whether [query] (already trimmed) is in the Arabic name or, ignoring
/// case, the English one.
bool matchesQuery(String query, String name, Map<String, String> names) =>
    query.isEmpty ||
    (names['ar'] ?? name).contains(query) ||
    name.contains(query) ||
    (names['en'] ?? '').toLowerCase().contains(query.toLowerCase());

/// The products shown for the chosen filters at [now] (default: the current
/// time), in their list order.
List<Product> filterProducts(
  List<Product> all, {
  String? categoryId,
  StatusFilter status = StatusFilter.all,
  String query = '',
  Set<String> draftTargets = const {},
  DateTime? now,
}) => [
  for (final p in all)
    if ((categoryId == null || p.categoryId == categoryId) &&
        matchesStatus(
          status,
          isAvailable: p.isAvailableAt(now ?? DateTime.now()),
          drafted: draftTargets.contains('products/${p.id}'),
        ) &&
        matchesQuery(query, p.name, p.names))
      p,
];

/// The ingredients shown for the chosen filters at [now], by Arabic name. A
/// category filter keeps the ingredients its definition allows.
List<Ingredient> filterIngredients(
  Iterable<Ingredient> all, {
  CategoryDefinition? category,
  StatusFilter status = StatusFilter.all,
  String query = '',
  Set<String> draftTargets = const {},
  DateTime? now,
}) {
  String ar(Ingredient i) => i.names['ar'] ?? i.name;
  final at = now ?? DateTime.now();
  return [
    for (final i in all)
      if ((category == null || category.allowedIngredientIds.contains(i.id)) &&
          matchesStatus(
            status,
            isAvailable: i.isAvailableAt(at),
            drafted: draftTargets.contains('ingredients/${i.id}'),
          ) &&
          matchesQuery(query, i.name, i.names))
        i,
  ]..sort((a, b) => ar(a).compareTo(ar(b)));
}

/// Each size's full price in the definition's size order (base + delta), or
/// the base price alone when the product has no sizes.
List<Piasters> sizePrices(Product p, CategoryDefinition? def) {
  final sized = [
    for (final s in def?.sizes ?? const <SizeOption>[])
      if (p.sizeDeltas[s.id] case final delta?) p.basePrice + delta,
  ];
  return sized.isEmpty ? [p.basePrice] : sized;
}
