// A category page's groups and search.
import 'package:core/core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:storefront/features/menu/domain/category_filter.dart';
import 'package:storefront/features/menu/domain/menu.dart';

import '../cart/cart_test.dart' show def, ing;

// TEMP fixtures, not owner data.
Product item(String id, String name, String group, String ingredient) =>
    Product(
      id: id,
      categoryId: 'cat',
      name: name,
      description: '',
      basePrice: 10000,
      imageAssetId: 'final_$id',
      isAvailable: true,
      groupId: group,
      defaults: [
        ProductIngredient(ingredientId: ingredient, qty: 1, removable: true),
      ],
    );

void main() {
  const groups = [
    ProductGroup(id: 'savory', name: 'S'),
    ProductGroup(id: 'sweet', name: 'W'),
    ProductGroup(id: 'empty', name: 'E'),
  ];
  final menu = Menu.assemble(
    definitions: {
      'cat': CategoryDefinition(
        id: def.id,
        definitionVersion: def.definitionVersion,
        name: def.name,
        base: def.base,
        allowedIngredientIds: def.allowedIngredientIds,
        placement: def.placement,
        constraints: def.constraints,
        sizes: def.sizes,
        optionGroups: def.optionGroups,
        animation: def.animation,
        assetSpecs: def.assetSpecs,
        productGroups: groups,
      ),
    },
    contents: const [
      CategoryContent(categoryId: 'cat', isVisible: true, displayOrder: 0),
    ],
    products: [
      item('a', 'Tuna', 'savory', 'olive'),
      item('b', 'Banana', 'sweet', 'cheese'),
    ],
    ingredients: [ing('cheese'), ing('olive')],
    assets: const [],
  );
  final category = menu.categories.single;
  List<String> ids(CategoryFilter f) => [
    for (final p in f.products(category, menu)) p.id,
  ];

  test('only groups that hold products are offered', () {
    expect(
      [for (final g in CategoryFilter.groupsOf(category)) g.id],
      ['savory', 'sweet'],
    );
  });

  test('a group and a search narrow the products', () {
    expect(ids(const CategoryFilter()), ['a', 'b']);
    expect(ids(const CategoryFilter(groupId: 'sweet')), ['b']);
    final tuna = CategoryFilter(query: CategoryFilter.normalize('  TUN '));
    expect(ids(tuna), ['a']);
    // A default ingredient's name matches too.
    expect(ids(const CategoryFilter(query: 'n_olive')), ['a']);
    expect(ids(const CategoryFilter(groupId: 'sweet', query: 'tuna')), []);
  });

  test('a product is found with its category', () {
    expect(menu.findProduct('b')?.product.name, 'Banana');
    expect(menu.findProduct('b')?.category.definition.id, 'cat');
    expect(menu.findProduct('missing'), isNull);
  });
}
