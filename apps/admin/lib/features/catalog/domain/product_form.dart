import 'package:category_definitions/category_definitions.dart';
import 'package:core/core.dart';

import '../../../core/domain/names.dart';
import '../../../core/strings/app_strings.dart';
import '../../drafts/domain/draft.dart';
import 'product_ids.dart';

/// What the product form holds, as typed (money in pounds).
class ProductFormInput {
  const ProductFormInput({
    required this.nameAr,
    required this.nameEn,
    required this.description,
    required this.basePrice,
    required this.displayOrder,
    required this.sizeDeltas,
    required this.optionDeltas,
    required this.defaults,
    required this.groupId,
    required this.isAvailable,
    required this.unavailableUntil,
  });

  final String nameAr;
  final String nameEn;
  final String description;
  final String basePrice;
  final String displayOrder;

  /// Price difference of each size and option choice, by id.
  final Map<String, String> sizeDeltas;
  final Map<String, String> optionDeltas;
  final List<ProductIngredient> defaults;
  final String? groupId;
  final bool isAvailable;

  /// The stop until a time the save keeps (see [keptUnavailableUntil]).
  final int? unavailableUntil;
}

/// The product a form builds, or why it cannot: [issues] lists every
/// problem and [fieldErrors] puts one on its field, by validator path
/// (`basePrice`, `sizeDeltas.m`, `groupId`...).
class ProductFormResult {
  const ProductFormResult({
    required this.product,
    required this.issues,
    required this.fieldErrors,
  });

  /// Null when there are [issues].
  final Product? product;
  final List<String> issues;
  final Map<String, String> fieldErrors;
}

/// The stop until a time a save keeps: the live one (a draft applies on top
/// of the live record and must not wipe or revive it), unless the switch was
/// used ([cleared]).
int? keptUnavailableUntil({required bool cleared, required int? live}) =>
    cleared ? null : live;

/// Ids no new product may take: every product and every product draft.
Set<String> takenProductIds(List<Product> products, List<Draft> drafts) => {
  for (final p in products) p.id,
  for (final d in drafts)
    if (d.kind == DraftKind.product) d.recordId,
};

/// The product [input] describes in [def], checked with the same validator
/// as the catalog (P3-02). [original] is the product edited (null for a new
/// one, which gets a fresh id not in [takenIds]).
ProductFormResult buildProduct({
  required ProductFormInput input,
  required CategoryDefinition def,
  required Product? original,
  required Set<String> takenIds,
  required Set<String> ingredientIds,
}) {
  final issues = <String>[];
  final fieldErrors = <String, String>{};
  int moneyOf(String text, String label, String field) {
    final v = AppStrings.parseEgp(text);
    if (v == null) {
      issues.add('$label: ${AppStrings.invalidMoney}');
      fieldErrors[field] = AppStrings.invalidMoney;
    }
    return v ?? 0;
  }

  final base = moneyOf(input.basePrice, AppStrings.basePrice, 'basePrice');
  final sizes = {
    for (final e in input.sizeDeltas.entries)
      e.key: moneyOf(e.value, AppStrings.sizePrices, 'sizeDeltas.${e.key}'),
  };
  final options = {
    for (final e in input.optionDeltas.entries)
      e.key: moneyOf(e.value, AppStrings.optionPrices, 'optionDeltas.${e.key}'),
  };
  final order = int.tryParse(input.displayOrder.trim());
  if (order == null) issues.add(AppStrings.issue('displayOrder'));
  final nameAr = input.nameAr.trim(), nameEn = input.nameEn.trim();
  final id =
      original?.id ??
      newProductId(
        categoryId: def.id,
        name: nameEn.isNotEmpty ? nameEn : nameAr,
        taken: takenIds,
      );
  final product = Product(
    id: id,
    categoryId: def.id,
    name: nameAr,
    names: namesFrom(nameAr, nameEn),
    description: input.description.trim(),
    basePrice: base,
    imageAssetId: original?.imageAssetId ?? 'final_$id',
    defaults: List.of(input.defaults),
    isAvailable: input.isAvailable,
    unavailableUntil: input.unavailableUntil,
    sizeDeltas: sizes,
    optionDeltas: options,
    displayOrder: order ?? 0,
    groupId: input.groupId,
  );
  for (final i in validateProduct(product, def, ingredientIds: ingredientIds)) {
    final message = AppStrings.productIssue(i.path, product, def);
    issues.add(message);
    // An unreadable number keeps its own message on the field.
    fieldErrors.putIfAbsent(i.path, () => message);
  }
  final unique = issues.toSet().toList();
  return ProductFormResult(
    product: unique.isEmpty ? product : null,
    issues: unique,
    fieldErrors: fieldErrors,
  );
}

/// [d] with another [qty] or [removable] (refund settings kept).
ProductIngredient copyDefault(
  ProductIngredient d, {
  int? qty,
  bool? removable,
}) => ProductIngredient(
  ingredientId: d.ingredientId,
  qty: qty ?? d.qty,
  removable: removable ?? d.removable,
  refundOnRemove: d.refundOnRemove,
  refundAmount: d.refundAmount,
);

/// Ingredients [def] allows that exist and are not defaults yet.
List<String> addableDefaults(
  CategoryDefinition def,
  Map<String, Ingredient> ingredients,
  List<ProductIngredient> defaults,
) => [
  for (final id in def.allowedIngredientIds)
    if (ingredients.containsKey(id) &&
        !defaults.any((d) => d.ingredientId == id))
      id,
];
