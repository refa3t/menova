import 'package:core/core.dart';

import '../../../core/strings/app_strings.dart';
import 'menu.dart';

/// What a category page shows: its product groups that have products, and
/// the products in the chosen group that match the search. Pure: no I/O.
class CategoryFilter {
  const CategoryFilter({this.groupId, this.query = ''});

  /// The chosen group; null shows every group.
  final String? groupId;

  /// The search, trimmed and lower case ([normalize]).
  final String query;

  static String normalize(String typed) => typed.trim().toLowerCase();

  /// The category's groups that hold at least one product.
  static List<ProductGroup> groupsOf(MenuCategory category) => [
    for (final g in category.definition.productGroups)
      if (category.products.any((p) => p.groupId == g.id)) g,
  ];

  List<Product> products(MenuCategory category, Menu menu) => [
    for (final p in category.products)
      if ((groupId == null || p.groupId == groupId) && _matches(p, menu)) p,
  ];

  /// A product matches by its name or a default ingredient's, in either
  /// language.
  bool _matches(Product p, Menu menu) {
    if (query.isEmpty) return true;
    final names = [
      p.name,
      AppStrings.localized(p.name, p.names),
      for (final d in p.defaults)
        if (menu.ingredients[d.ingredientId] case final i?) ...[
          i.name,
          AppStrings.localized(i.name, i.names),
        ],
    ];
    return names.any((n) => n.toLowerCase().contains(query));
  }
}
