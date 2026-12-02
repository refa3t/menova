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
