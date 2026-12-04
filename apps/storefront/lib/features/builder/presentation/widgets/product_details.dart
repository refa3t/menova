import 'package:core/core.dart';
import 'package:flutter/material.dart';
import 'package:product_builder/product_builder.dart';

import '../../../../core/strings/app_strings.dart';
import '../../../../core/theme/app_theme.dart';
import '../builder_changes.dart';
import '../builder_ingredients.dart';
import '../builder_providers.dart';
import 'builder_section.dart';
import 'change_chips.dart';
import 'choice_selectors.dart';
import 'ingredient_grid.dart';
import 'notes_field.dart';

/// The product's name, description and price with reset beside it and
/// the guest's changes under it, and every control that changes what is
/// built: size, options, ingredients, add-ons and notes. A refused change
/// is reported in a snack bar.
class ProductDetails extends StatelessWidget {
  const ProductDetails({
    super.key,
    required this.state,
    required this.controller,
    required this.ingredients,
    required this.price,
  });

  final BuilderState state;
  final BuilderController controller;
  final BuilderIngredients ingredients;
  final PriceBreakdown? price;

  @override
  Widget build(BuildContext context) {
    final def = state.definition;
    final product = state.product;
    final description = _description();
    void report(BuilderRejection? r) => _report(context, r);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          AppStrings.localized(product.name, product.names),
          style: const TextStyle(fontSize: 34, fontWeight: FontWeight.w800),
        ),
        if (description.isNotEmpty) ...[
          const SizedBox(height: 6),
          Text(
            description,
            style: const TextStyle(fontSize: 16, color: AppColors.textMuted),
          ),
        ],
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: switch (price) {
                final price? => Text(
                  AppStrings.price(price.total),
                  style: const TextStyle(
                    fontSize: 30,
                    fontWeight: FontWeight.w800,
                    color: AppColors.primary,
                  ),
                ),
                null => const SizedBox.shrink(),
              },
            ),
            // Shown only when modified, beside the price so it needs no
            // scrolling (screens proposal a).
            if (state.isModified)
              TextButton.icon(
                onPressed: controller.reset,
                icon: const Icon(Icons.restart_alt),
                label: Text(AppStrings.reset),
                style: TextButton.styleFrom(minimumSize: const Size(44, 44)),
              ),
          ],
        ),
        ChangeChips(changes: BuilderChanges.of(state, ingredients.menu)),
        if (def.sizes.isNotEmpty)
          Container(
            margin: const EdgeInsets.only(top: 20),
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            decoration: BoxDecoration(
              color: AppColors.card,
              border: Border.all(color: AppColors.border),
              borderRadius: BorderRadius.circular(AppRadii.panel),
            ),
            child: BuilderSection(
              icon: Icons.local_pizza_outlined,
              title: AppStrings.size,
              child: SizeSelector(
                sizes: def.sizes,
                selectedId: state.selection.sizeId,
                extraOf: (id) => product.sizeDeltas[id] ?? 0,
                onSelected: (id) => report(controller.selectSize(id)),
              ),
            ),
          ),
        for (final g in def.optionGroups)
          if (g.choices.length > 1)
            Padding(
              padding: const EdgeInsets.only(top: 16),
              child: OptionGroupSelector(
                group: g,
                selectedId: state.selection.options[g.id],
                extraOf: (id) => product.optionDeltas[id] ?? 0,
                onSelected: (id) => report(controller.selectOption(g.id, id)),
              ),
            ),
        if (ingredients.gridItems.isNotEmpty)
          BuilderSection(
            icon: Icons.restaurant_menu,
            title: AppStrings.ingredients,
            child: _grid(ingredients.gridItems, report),
          ),
        for (final g in ingredients.addOnGroups)
          if (ingredients.addOnsOf(g) case final items when items.isNotEmpty)
            BuilderSection(
              icon: Icons.add_circle_outline,
              title: AppStrings.localized(g.name, g.names),
              child: _grid(items, report),
            ),
        BuilderSection(
          icon: Icons.edit_note,
          title: AppStrings.notes,
          child: NotesField(
            initial: state.selection.notes,
            onChanged: controller.setNotes,
          ),
        ),
      ],
    );
  }

  /// The product's description, or its ingredients when it has none.
  String _description() {
    final product = state.product;
    if (product.description.isNotEmpty) return product.description;
    return [
      for (final d in product.defaults)
        if (ingredients.menu.ingredients[d.ingredientId] case final i?)
          AppStrings.localized(i.name, i.names),
    ].join(' · ');
  }

  Widget _grid(
    Iterable<Ingredient> items,
    void Function(BuilderRejection?) report,
  ) {
    final sizeId = state.selection.sizeId;
    return IngredientGrid(
      items: [
        for (final i in items)
          IngredientTileData(
            id: i.id,
            name: AppStrings.localized(i.name, i.names),
            imageUrl: ingredients.filesOf(i).first,
            qty: state.qtyOf(i.id),
            defaultQty: state.defaultQtyOf(i.id),
            canRemove: state.canRemove(i.id),
            priceLabel: AppStrings.plusPrice(
              (i.extraPrice * i.multiplierFor(sizeId)).round(),
            ),
          ),
      ],
      onAdd: (id) => report(controller.add(id)),
      onRemove: (id) => report(controller.remove(id)),
    );
  }

  /// Tells the guest why a change was refused; nothing when it was not.
  static void _report(BuildContext context, BuilderRejection? rejection) {
    if (rejection == null) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(_rejectionMessage(rejection))));
  }
}

/// The guest-facing reason for [rejection].
String _rejectionMessage(BuilderRejection rejection) => switch (rejection) {
  BuilderRejection.maxQty => AppStrings.maxQtyReached,
  BuilderRejection.notRemovable => AppStrings.notRemovable,
  BuilderRejection.unavailable => AppStrings.unavailable,
  BuilderRejection.notAllowed ||
  BuilderRejection.unknownChoice => AppStrings.notAllowed,
};
