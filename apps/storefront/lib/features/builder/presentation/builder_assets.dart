import 'package:core/core.dart';
import 'package:flutter/widgets.dart';

import '../../menu/domain/menu.dart';

/// Every file of [asset]: its main image, then its shape variants.
List<String> assetFiles(Asset asset) => [asset.secureUrl, ...asset.variants];

/// The files of [ingredient]'s image, or none when it has no asset.
List<String> ingredientFiles(Ingredient ingredient, Menu menu) =>
    switch (menu.assets[ingredient.assetId]) {
      final a? => assetFiles(a),
      null => const [],
    };

/// The images the category's animation steps declare (each step's `images`
/// roles), resolved to their files: all the sequence can draw, so all that
/// is worth decoding ahead. An animation asset no step names (e.g. a
/// retired step's frames) is left out.
Map<String, List<String>> animationImages(CategoryDefinition def, Menu menu) =>
    {
      for (final s in def.animation)
        if (s.params['images'] case final Map roles)
          for (final e in roles.entries)
            if (menu.assets[e.value] case final a?) '${e.key}': assetFiles(a),
    };

/// What the builder of [def] may draw: its ingredients, its bases and the
/// images its animation steps declare. Of the animation assets, only those:
/// every decoded image stays in (GPU) memory, and a phone has little of it.
Set<String> builderAssetUrls(CategoryDefinition def, Menu menu) => {
  for (final id in def.allowedIngredientIds)
    if (menu.ingredients[id] case final i?)
      if (menu.assets[i.assetId] case final a?) ...assetFiles(a),
  for (final a in menu.assets.values)
    if (a.kind == 'base' && a.allowedCategoryIds.contains(def.id))
      ...assetFiles(a),
  for (final files in animationImages(def, menu).values) ...files,
};

/// Precaches [builderAssetUrls] when the product opens (5.6), so added
/// ingredients appear without a loading gap. A failed image is left out.
void precacheBuilderAssets(
  BuildContext context,
  CategoryDefinition def,
  Menu menu,
) {
  for (final url in builderAssetUrls(def, menu)) {
    precacheImage(NetworkImage(url), context, onError: (_, _) {});
  }
}
