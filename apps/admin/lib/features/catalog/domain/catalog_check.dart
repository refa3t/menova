import 'package:category_definitions/category_definitions.dart';
import 'package:core/core.dart';

import '../../audit/domain/audited_change.dart';

/// The kind `checkCatalog` gives a finding about a product.
const productFinding = 'product';

/// The products [findings] are about, among [products].
List<Product> brokenProducts(
  List<CatalogFinding> findings,
  Map<String, Product> byId,
) => [
  for (final f in findings)
    if (f.kind == productFinding) ?byId[f.id],
];

/// A product on sale that guests cannot order at the moment because one or
/// more of its non-removable defaults are stopped (`productAvailableAt`).
typedef EssentialStop = ({Product product, List<String> ingredientIds});

/// The products switched on whose non-removable defaults are stopped at
/// [now], in [products] order. Not broken: they come back with the
/// ingredient, so they are shown with the reason, not taken off sale.
List<EssentialStop> essentialStops(
  Iterable<Product> products,
  Map<String, Ingredient> ingredients,
  DateTime now,
) => [
  for (final p in products)
    if (p.isAvailableAt(now))
      if (stoppedEssentialIngredients(p, ingredients, now) case final ids
          when ids.isNotEmpty)
        (product: p, ingredientIds: ids),
];

/// The Arabic names of the ingredients [ids] (their id if unknown).
List<String> ingredientNames(
  List<String> ids,
  Map<String, Ingredient> ingredients,
) => [
  for (final id in ids)
    ingredients[id]?.names['ar'] ?? ingredients[id]?.name ?? id,
];

/// The audited saves that take the [broken] products still on sale off it
/// (P3-06).
List<AuditedChange> disableBrokenChanges(List<Product> broken) => [
  for (final p in broken)
    if (p.isAvailable)
      AuditedChange(
        action: 'validateCatalog',
        path: 'products/${p.id}',
        before: p.toJson(),
        after: {...p.toJson(), 'isAvailable': false},
      ),
];
