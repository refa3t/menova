import 'package:category_definitions/category_definitions.dart';
import 'package:core/core.dart';

import '../../../core/domain/names.dart';
import '../../../core/strings/app_strings.dart';
import '../../assets/domain/asset_versions.dart';

/// The ingredient an edit form builds, or why it cannot be saved.
class IngredientFormResult {
  const IngredientFormResult({
    required this.ingredient,
    required this.issues,
    required this.priceError,
  });

  /// Null when there are [issues].
  final Ingredient? ingredient;
  final List<String> issues;

  /// The message on the extra price field, if any.
  final String? priceError;
}

/// [original] with the form's names, extra price (in pounds), image,
/// availability and kept stop until a time, checked by `validateIngredient`
/// against the ingredient images ([ingredientAssets]).
IngredientFormResult buildIngredient({
  required Ingredient original,
  required String nameAr,
  required String nameEn,
  required String extraPrice,
  required String? assetId,
  required bool isAvailable,
  required int? unavailableUntil,
  required Set<String> ingredientAssets,
}) {
  final price = AppStrings.parseEgp(extraPrice);
  final ar = nameAr.trim(), en = nameEn.trim();
  final after = Ingredient(
    id: original.id,
    name: ar,
    names: namesFrom(ar, en),
    assetId: assetId ?? original.assetId,
    extraPrice: price ?? 0,
    isAvailable: isAvailable,
    unavailableUntil: unavailableUntil,
    sizeMultipliers: original.sizeMultipliers,
  );
  final found = validateIngredient(after, ingredientAssets: ingredientAssets);
  final issues = {
    if (price == null) '${AppStrings.extraPrice}: ${AppStrings.invalidMoney}',
    for (final i in found) AppStrings.issue(i.path),
  }.toList();
  return IngredientFormResult(
    ingredient: issues.isEmpty ? after : null,
    issues: issues,
    priceError: price == null
        ? AppStrings.invalidMoney
        : found.any((i) => i.path == 'extraPrice')
        ? AppStrings.issue('extraPrice')
        : null,
  );
}

/// Ids of the assets an ingredient may use as its image.
Set<String> ingredientAssetIds(Map<String, Asset> assets) => {
  for (final e in assets.entries)
    if (e.value.kind == ingredientImageKind) e.key,
};
