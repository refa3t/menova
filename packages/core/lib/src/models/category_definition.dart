import 'definition_choices.dart';
import 'definition_specs.dart';
import 'json.dart';

export 'definition_choices.dart';
export 'definition_specs.dart';

/// Static, developer-owned category definition (DATA-02). Lives in
/// `definitions/` in the repo, never in Firestore.
class CategoryDefinition {
  const CategoryDefinition({
    required this.id,
    required this.definitionVersion,
    required this.name,
    this.names = const {},
    required this.base,
    required this.allowedIngredientIds,
    required this.placement,
    required this.constraints,
    required this.sizes,
    required this.optionGroups,
    required this.animation,
    required this.assetSpecs,
    this.layerOverrides = const {},
    this.ingredientMotion = const {},
    this.productGroups = const [],
    this.addOnGroups = const [],
  });

  final String id;
  final int definitionVersion;
  final String name;

  /// Display names by language code ('en', 'ar'); [name] is the
  /// fallback (and the name frozen into orders for the kitchen).
  final Map<String, String> names;
  final BaseSpec base;
  final List<String> allowedIngredientIds;
  final PlacementSpec placement;
  final CustomizationConstraints constraints;

  /// Supported sizes. Empty means the category has no size selector.
  final List<SizeOption> sizes;
  final List<OptionGroup> optionGroups;
  final List<StepSpec> animation;

  /// Asset spec per asset kind (e.g. `base`, `ingredient`).
  final Map<String, AssetSpec> assetSpecs;

  /// Per-ingredient layer order overriding the asset default (definition wins).
  final Map<String, int> layerOverrides;

  /// Enter/exit motion profile per ingredient (ANIMATIONS.md 4). Ingredients
  /// without an entry use the builder engine's default profiles.
  final Map<String, IngredientMotion> ingredientMotion;

  /// Ordered groups the menu uses to organise this category's products
  /// (e.g. chicken, meats). Empty means no grouping.
  final List<ProductGroup> productGroups;

  /// Ingredients offered to products as extras in sections of their own
  /// (e.g. sauces), besides each product's own ingredients. Empty means
  /// none.
  final List<AddOnGroup> addOnGroups;

  factory CategoryDefinition.fromJson(Json j) => CategoryDefinition(
    id: req(j, 'id'),
    definitionVersion: req(j, 'definitionVersion'),
    name: req(j, 'name'),
    names: namesOf(j),
    base: BaseSpec.fromJson(req(j, 'base')),
    allowedIngredientIds: strList(j, 'allowedIngredientIds'),
    placement: PlacementSpec.fromJson(req(j, 'placement')),
    constraints: CustomizationConstraints.fromJson(req(j, 'constraints')),
    sizes: reqList(j, 'sizes', SizeOption.fromJson),
    optionGroups: reqList(j, 'optionGroups', OptionGroup.fromJson),
    animation: reqList(j, 'animation', StepSpec.fromJson),
    assetSpecs: mapOf(j, 'assetSpecs', (v) => AssetSpec.fromJson(v as Json)),
    layerOverrides: mapOf(j, 'layerOverrides', toInt),
    ingredientMotion: mapOf(
      j,
      'ingredientMotion',
      (v) => IngredientMotion.fromJson(v as Json),
    ),
    productGroups: j['productGroups'] == null
        ? const []
        : reqList(j, 'productGroups', ProductGroup.fromJson),
    addOnGroups: j['addOnGroups'] == null
        ? const []
        : reqList(j, 'addOnGroups', AddOnGroup.fromJson),
  );

  Json toJson() => {
    'id': id,
    'definitionVersion': definitionVersion,
    'name': name,
    'names': names,
    'base': base.toJson(),
    'allowedIngredientIds': allowedIngredientIds,
    'placement': placement.toJson(),
    'constraints': constraints.toJson(),
    'sizes': [for (final s in sizes) s.toJson()],
    'optionGroups': [for (final g in optionGroups) g.toJson()],
    'animation': [for (final s in animation) s.toJson()],
    'assetSpecs': {for (final e in assetSpecs.entries) e.key: e.value.toJson()},
    'layerOverrides': layerOverrides,
    'ingredientMotion': {
      for (final e in ingredientMotion.entries) e.key: e.value.toJson(),
    },
    'productGroups': [for (final g in productGroups) g.toJson()],
    if (addOnGroups.isNotEmpty)
      'addOnGroups': [for (final g in addOnGroups) g.toJson()],
  };

  @override
  bool operator ==(Object other) =>
      other is CategoryDefinition &&
      other.id == id &&
      other.definitionVersion == definitionVersion &&
      other.name == name &&
      mapEq(other.names, names) &&
      other.base == base &&
      listEq(other.allowedIngredientIds, allowedIngredientIds) &&
      other.placement == placement &&
      other.constraints == constraints &&
      listEq(other.sizes, sizes) &&
      listEq(other.optionGroups, optionGroups) &&
      listEq(other.animation, animation) &&
      mapEq(other.assetSpecs, assetSpecs) &&
      mapEq(other.layerOverrides, layerOverrides) &&
      mapEq(other.ingredientMotion, ingredientMotion) &&
      listEq(other.productGroups, productGroups) &&
      listEq(other.addOnGroups, addOnGroups);

  @override
  int get hashCode => Object.hash(
    id,
    definitionVersion,
    name,
    mapHash(names),
    base,
    Object.hashAll(allowedIngredientIds),
    placement,
    constraints,
    Object.hashAll(sizes),
    Object.hashAll(optionGroups),
    Object.hashAll(animation),
    mapHash(assetSpecs),
    mapHash(layerOverrides),
    mapHash(ingredientMotion),
    Object.hashAll(productGroups),
    Object.hashAll(addOnGroups),
  );

  /// The add-on groups offered to products of [productGroupId].
  List<AddOnGroup> addOnGroupsFor(String? productGroupId) => [
    for (final g in addOnGroups)
      if (g.productGroupIds.isEmpty ||
          g.productGroupIds.contains(productGroupId))
        g,
  ];
}
