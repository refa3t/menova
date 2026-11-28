import 'package:core/core.dart';
import 'package:product_builder/product_builder.dart';

import '../../menu/domain/menu.dart';
import 'builder_assets.dart';

/// Which ingredients the open product shows, and where: every drawable one
/// on the canvas, this product's own in the ingredients grid, and the
/// add-on groups (e.g. sauces) each in a section of its own.
class BuilderIngredients {
  BuilderIngredients._(
    this.menu,
    this.addOnGroups,
    this.available,
    this.gridItems,
  ) : _byId = {for (final i in available) i.id: i};

  factory BuilderIngredients(BuilderState state, Menu menu) {
    final def = state.definition;
    // Everything that can be drawn (the canvas needs any selected piece).
    final available = [
      for (final id in def.allowedIngredientIds)
        if (menu.ingredients[id] case final i?
            when ingredientFiles(i, menu).isNotEmpty)
          i,
    ];
    // The grid offers this product's own ingredients only (owner request),
    // plus anything already selected, e.g. an extra on an edited cart line.
    // The add-on groups offered to the product each get a section of their
    // own, their ingredients only there.
    final addOns = def.addOnGroupsFor(state.product.groupId);
    final inAddOns = {for (final g in addOns) ...g.ingredientIds};
    final productIds = {for (final d in state.product.defaults) d.ingredientId};
    final gridItems = [
      for (final i in available)
        if (!inAddOns.contains(i.id) &&
            (productIds.contains(i.id) || state.qtyOf(i.id) > 0))
          i,
    ];
    return BuilderIngredients._(menu, addOns, available, gridItems);
  }

  final Menu menu;

  /// The add-on groups offered to the product.
  final List<AddOnGroup> addOnGroups;

  /// Every ingredient the canvas can draw.
  final List<Ingredient> available;

  /// The ingredients grid: the product's own, and anything selected.
  final List<Ingredient> gridItems;

  final Map<String, Ingredient> _byId;

  /// The drawable ingredients of [group], in its order.
  List<Ingredient> addOnsOf(AddOnGroup group) => [
    for (final id in group.ingredientIds) ?_byId[id],
  ];

  /// The files of [ingredient]'s image (main, then variants).
  List<String> filesOf(Ingredient ingredient) =>
      ingredientFiles(ingredient, menu);
}
