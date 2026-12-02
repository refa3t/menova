import 'package:core/core.dart';

import 'issues.dart';
import 'price_caps.dart';

/// Whether every product of [def] must name a product group: some add-on
/// group is offered only to some product groups, so a product without one
/// would get none of those add-ons.
bool productGroupRequired(CategoryDefinition def) =>
    def.addOnGroups.any((g) => g.productGroupIds.isNotEmpty);

/// Validates a product against its category definition (P3-02, and the
/// catalog check of P3-06): the admin may edit content only within what the
/// developer's definition allows, and prices only within [PriceCaps].
/// [ingredientIds] are the ingredient records that exist; null skips that
/// check.
List<DefinitionIssue> validateProduct(
  Product p,
  CategoryDefinition def, {
  Set<String>? ingredientIds,
}) {
  final log = IssueLog();
  if (p.id.trim().isEmpty) log.add('id', 'must not be empty');
  if (p.categoryId != def.id) {
    log.add('categoryId', 'is "${p.categoryId}", definition is "${def.id}"');
  }
  log.requireName(p.name, p.names);
  _prices(log, p, def);
  _defaults(log, p, def, ingredientIds);
  _group(log, p, def);
  if (p.displayOrder < 0) log.add('displayOrder', 'must be >= 0');
  _unavailableUntil(log, p.unavailableUntil);
  return log.issues;
}

/// Every size's price is the base price plus that size's delta (a size
/// without one costs the base price); size and option prices only for what
/// the definition offers, within the caps.
void _prices(IssueLog log, Product p, CategoryDefinition def) {
  const maxPrice = PriceCaps.maxProductPrice;
  final base = p.basePrice;
  final baseOk = base > 0 && base <= maxPrice;
  if (!baseOk) {
    log.add('basePrice', 'must be above zero and at most ${egp(maxPrice)}');
  }
  final sizes = {for (final s in def.sizes) s.id};
  for (final e in p.sizeDeltas.entries) {
    final path = 'sizeDeltas.${e.key}';
    if (!sizes.contains(e.key)) log.add(path, 'unknown size');
    if (e.value < 0) log.add(path, 'must be >= 0');
    // A base price over the cap is reported once, on the base price.
    if (baseOk && base + e.value > maxPrice) {
      log.add(
        path,
        'the size costs ${egp(base + e.value)}, over ${egp(maxPrice)}',
      );
    }
  }
  final choices = {
    for (final g in def.optionGroups)
      for (final c in g.choices) c.id,
  };
  for (final e in p.optionDeltas.entries) {
    final path = 'optionDeltas.${e.key}';
    if (!choices.contains(e.key)) log.add(path, 'unknown option');
    if (e.value < 0 || e.value > PriceCaps.maxOptionDelta) {
      log.add(path, 'must be 0 to ${egp(PriceCaps.maxOptionDelta)}');
    }
  }
}

/// Default ingredients: allowed by the category, defined, once each.
void _defaults(
  IssueLog log,
  Product p,
  CategoryDefinition def,
  Set<String>? ingredientIds,
) {
  final seen = <String>{};
  for (final (i, d) in p.defaults.indexed) {
    final path = 'defaults[$i]';
    if (!seen.add(d.ingredientId)) {
      log.add(path, '"${d.ingredientId}" listed twice');
    }
    if (!def.allowedIngredientIds.contains(d.ingredientId)) {
      log.add(path, '"${d.ingredientId}" is not allowed in ${def.id}');
    }
    if (ingredientIds != null && !ingredientIds.contains(d.ingredientId)) {
      log.add(path, '"${d.ingredientId}" has no ingredient record');
    }
    if (d.qty < 1) log.add('$path.qty', 'must be >= 1');
    if (d.refundAmount < 0) log.add('$path.refundAmount', 'must be >= 0');
  }
}

void _group(IssueLog log, Product p, CategoryDefinition def) {
  final group = p.groupId;
  if (group == null) {
    if (productGroupRequired(def)) {
      log.add('groupId', 'required: some add-ons are offered by product group');
    }
  } else if (def.productGroups.isNotEmpty &&
      !def.productGroups.any((g) => g.id == group)) {
    log.add('groupId', 'unknown group "$group"');
  }
}

/// An optional stop until a time (epoch milliseconds), as the rules accept.
void _unavailableUntil(IssueLog log, int? until) {
  if (until case final u? when u <= 0) {
    log.add('unavailableUntil', 'must be above zero');
  }
}

/// Validates an ingredient record the admin edits (P3-03); its extra price
/// stays within [PriceCaps]. [ingredientAssets] are the asset ids of kind
/// `ingredient`; null skips that check.
List<DefinitionIssue> validateIngredient(
  Ingredient i, {
  Set<String>? ingredientAssets,
}) {
  final log = IssueLog();
  if (i.id.trim().isEmpty) log.add('id', 'must not be empty');
  log.requireName(i.name, i.names);
  if (i.extraPrice <= 0 || i.extraPrice > PriceCaps.maxExtraPrice) {
    log.add(
      'extraPrice',
      'must be above zero and at most ${egp(PriceCaps.maxExtraPrice)}',
    );
  }
  for (final e in i.sizeMultipliers.entries) {
    if (e.value <= 0) {
      log.add('sizeMultipliers.${e.key}', 'must be above zero');
    }
  }
  if (ingredientAssets != null && !ingredientAssets.contains(i.assetId)) {
    log.add('assetId', 'unknown ingredient image "${i.assetId}"');
  }
  _unavailableUntil(log, i.unavailableUntil);
  return log.issues;
}
