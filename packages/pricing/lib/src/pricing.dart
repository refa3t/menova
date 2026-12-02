import 'package:core/core.dart';

/// Developer-owned pricing rules (CLAUDE.md 4.1). Pure data.
class PricingRules {
  const PricingRules({required this.version, required this.roundingStep});

  final int version;

  /// The item total is rounded once to the nearest multiple of this
  /// (piasters). 100 = nearest 1 EGP.
  final Piasters roundingStep;

  /// Owner-approved (P0-05): round each item total to the nearest 1 EGP.
  static const current = PricingRules(version: 2, roundingStep: 100);
}

/// Why an item cannot be priced. The server rejects these orders.
class PricingException implements Exception {
  const PricingException(this.code, [this.refId]);

  /// `maxQty`, `notAllowed`, `unknownSize`, `unknownOption`, `badQty`.
  final String code;
  final String? refId;

  @override
  String toString() =>
      'PricingException($code${refId == null ? '' : ', $refId'})';
}

/// Prices one item (CLAUDE.md 5.1):
///
/// ```
/// unit  = basePrice + sizeDelta + Σ optionDeltas
///       + Σ extraPrice × sizeMultiplier × extraQty − Σ refunds
/// total = round(max(0, unit) × itemQty)      // rounded once
/// extraQty = max(0, selectedQty − defaultQty)
/// ```
///
/// Defaults are always included in the base price and never charged as
/// extras. A refund applies only to removed default units of an ingredient
/// with `refundOnRemove`, and never exceeds that ingredient's extra price.
/// Pure function: no state, no I/O, no Flutter (ARC-04).
PriceBreakdown priceItem({
  required CategoryDefinition definition,
  required Product product,
  required Map<String, Ingredient> ingredients,
  required Selection selection,
  required int itemQty,
  PricingRules rules = PricingRules.current,
}) {
  if (itemQty < 1) throw const PricingException('badQty');
  final lines = <PriceLine>[
    PriceLine(kind: PriceLineKind.base, amount: product.basePrice),
    ?_sizeLine(definition, product, selection.sizeId),
    ..._optionLines(definition, product, selection.options),
    ..._ingredientLines(definition, product, ingredients, selection),
  ];
  final unitSubtotal = lines.fold<int>(0, (s, l) => s + l.amount);
  final raw = (unitSubtotal < 0 ? 0 : unitSubtotal) * itemQty;
  final total = _roundToStep(raw, rules.roundingStep);
  return PriceBreakdown(
    lines: lines,
    unitSubtotal: unitSubtotal,
    itemQty: itemQty,
    rounding: total - raw,
    total: total,
    ruleVersion: rules.version,
  );
}

/// The chosen size's price difference; null without a size or a difference.
PriceLine? _sizeLine(
  CategoryDefinition definition,
  Product product,
  String? sizeId,
) {
  if (sizeId == null) return null;
  if (!definition.sizes.any((s) => s.id == sizeId)) {
    throw PricingException('unknownSize', sizeId);
  }
  final delta = product.sizeDeltas[sizeId] ?? 0;
  if (delta == 0) return null;
  return PriceLine(kind: PriceLineKind.size, refId: sizeId, amount: delta);
}

/// Each chosen option's price difference (group id -> choice id).
List<PriceLine> _optionLines(
  CategoryDefinition definition,
  Product product,
  Map<String, String> options,
) => [
  for (final e in options.entries)
    if (_optionDelta(definition, product, e.key, e.value) case final delta
        when delta != 0)
      PriceLine(kind: PriceLineKind.option, refId: e.value, amount: delta),
];

Piasters _optionDelta(
  CategoryDefinition definition,
  Product product,
  String groupId,
  String choiceId,
) {
  final group = definition.optionGroups.where((g) => g.id == groupId);
  if (group.isEmpty || !group.first.choices.any((c) => c.id == choiceId)) {
    throw PricingException('unknownOption', choiceId);
  }
  return product.optionDeltas[choiceId] ?? 0;
}

/// Extras above the defaults and refunds for removed defaults, by
/// ingredient id in order.
List<PriceLine> _ingredientLines(
  CategoryDefinition definition,
  Product product,
  Map<String, Ingredient> ingredients,
  Selection selection,
) {
  final defaults = {for (final d in product.defaults) d.ingredientId: d};
  final ids = {...selection.ingredients.keys, ...defaults.keys}.toList()
    ..sort();
  final lines = <PriceLine>[];
  for (final id in ids) {
    final selected = selection.qtyOf(id);
    final d = defaults[id];
    final defaultQty = d?.qty ?? 0;
    if (selected > defaultQty) {
      lines.add(
        _extraLine(
          definition,
          ingredients,
          id,
          selected,
          defaultQty,
          selection.sizeId,
        ),
      );
    } else if (selected < defaultQty && d != null && d.refundOnRemove) {
      final refund = _refundLine(
        d,
        ingredients[id],
        defaultQty - selected,
        selection.sizeId,
      );
      if (refund != null) lines.add(refund);
    }
  }
  return lines;
}

/// [selected] units of ingredient [id] where the product has [defaultQty]:
/// the units above the default, charged at its extra price.
PriceLine _extraLine(
  CategoryDefinition definition,
  Map<String, Ingredient> ingredients,
  String id,
  int selected,
  int defaultQty,
  String? sizeId,
) {
  if (!definition.allowedIngredientIds.contains(id)) {
    throw PricingException('notAllowed', id);
  }
  // maxQty is the extra allowed above the default (owner, P0-05).
  if (selected > defaultQty + definition.constraints.maxQty) {
    throw PricingException('maxQty', id);
  }
  final ingredient = ingredients[id];
  if (ingredient == null) throw PricingException('notAllowed', id);
  final extraQty = selected - defaultQty;
  return PriceLine(
    kind: PriceLineKind.extra,
    refId: id,
    qty: extraQty,
    amount: _unitExtra(ingredient, sizeId) * extraQty,
  );
}

/// The refund for [removedQty] default units of [d], each at most the
/// ingredient's extra price; null when nothing is refunded.
PriceLine? _refundLine(
  ProductIngredient d,
  Ingredient? ingredient,
  int removedQty,
  String? sizeId,
) {
  final cap = ingredient == null ? 0 : _unitExtra(ingredient, sizeId);
  final perUnit = d.refundAmount < cap ? d.refundAmount : cap;
  if (perUnit <= 0) return null;
  return PriceLine(
    kind: PriceLineKind.refund,
    refId: d.ingredientId,
    qty: removedQty,
    amount: -perUnit * removedQty,
  );
}

/// Extra price of one unit for the size, in whole piasters (half up).
Piasters _unitExtra(Ingredient i, String? sizeId) =>
    (i.extraPrice * i.multiplierFor(sizeId)).round();

/// Nearest multiple of [step], halves rounded up.
Piasters _roundToStep(Piasters amount, Piasters step) {
  if (step <= 1) return amount;
  return ((amount + step ~/ 2) ~/ step) * step;
}
