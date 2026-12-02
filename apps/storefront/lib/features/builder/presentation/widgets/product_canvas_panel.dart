import 'package:core/core.dart';
import 'package:flutter/material.dart';
import 'package:product_builder/product_builder.dart';

import '../../../../core/theme/app_theme.dart';
import '../builder_ingredients.dart';

/// The product as built, drawn by the builder engine's canvas on its card.
class ProductCanvasPanel extends StatelessWidget {
  const ProductCanvasPanel({
    super.key,
    required this.state,
    required this.ingredients,
    required this.strategy,
    required this.baseImageUrl,
    required this.canvasKey,
    required this.piecesKey,
    required this.productHidden,
  });

  final BuilderState state;
  final BuilderIngredients ingredients;
  final PlacementStrategy strategy;
  final String baseImageUrl;

  /// Marks the canvas so the orchestrator can start the animation from it,
  /// and its pieces' own layer.
  final GlobalKey canvasKey;
  final GlobalKey piecesKey;

  /// While the add sequence runs, the product has left the page (it is in
  /// the oven, on the griddle, flying to the cart); its place stays.
  final bool productHidden;

  @override
  Widget build(BuildContext context) {
    final def = state.definition;
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadii.card),
      ),
      padding: const EdgeInsets.all(24),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: Visibility(
            visible: !productHidden,
            maintainSize: true,
            maintainAnimation: true,
            maintainState: true,
            child: BuilderCanvas(
              key: canvasKey,
              piecesKey: piecesKey,
              baseImageUrl: baseImageUrl,
              strategy: strategy,
              strategyByIngredient: strategiesByIngredient(def.placement),
              placementParams: def.placement.params,
              scale: state.sizeScale,
              density: state.sizeDensity,
              surface: state.activeBase.surface,
              layers: [for (final i in ingredients.available) _layerOf(i, def)],
            ),
          ),
        ),
      ),
    );
  }

  CanvasLayer _layerOf(Ingredient i, CategoryDefinition def) => CanvasLayer(
    ingredientId: i.id,
    imageUrls: ingredients.filesOf(i),
    enterProfile: def.ingredientMotion[i.id]?.enter ?? defaultEnterProfile,
    exitProfile: def.ingredientMotion[i.id]?.exit ?? defaultExitProfile,
    qty: state.qtyOf(i.id),
    defaultQty: state.defaultQtyOf(i.id),
    layerOrder:
        def.layerOverrides[i.id] ??
        ingredients.menu.assets[i.assetId]!.layerOrder,
  );
}
