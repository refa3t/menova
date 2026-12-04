import 'json.dart';

/// Shape and base assets of the product canvas.
class BaseSpec {
  const BaseSpec({
    required this.shape,
    required this.rawAssetId,
    this.cookedAssetId,
    this.surface = 1,
    this.menuCooked = false,
  });

  /// Registered shape key (e.g. `circle`), resolved by the builder engine.
  final String shape;
  final String rawAssetId;
  final String? cookedAssetId;

  /// How far the toppings reach on this base, as a share of how far they
  /// reach on the category's own base (radius). A base with a thicker rim
  /// (e.g. stuffed crust) leaves less: the canvas draws the toppings that
  /// much smaller around the centre, so none lies on the rim. In (0, 1].
  final double surface;

  /// Whether menu cards and previews draw the product on its cooked base
  /// (e.g. a cheese pan sold baked) instead of the raw one the builder
  /// starts from. Needs [cookedAssetId]. Default false: the raw base.
  final bool menuCooked;

  /// The base image menu cards and previews draw the product on.
  String get menuAssetId =>
      menuCooked ? (cookedAssetId ?? rawAssetId) : rawAssetId;

  factory BaseSpec.fromJson(Json j) => BaseSpec(
    shape: req(j, 'shape'),
    rawAssetId: req(j, 'rawAssetId'),
    cookedAssetId: opt(j, 'cookedAssetId'),
    surface: opt<num>(j, 'surface')?.toDouble() ?? 1,
    menuCooked: opt<bool>(j, 'menuCooked') ?? false,
  );

  Json toJson() => {
    'shape': shape,
    'rawAssetId': rawAssetId,
    if (cookedAssetId != null) 'cookedAssetId': cookedAssetId,
    if (surface != 1) 'surface': surface,
    if (menuCooked) 'menuCooked': true,
  };

  @override
  bool operator ==(Object other) =>
      other is BaseSpec &&
      other.shape == shape &&
      other.rawAssetId == rawAssetId &&
      other.cookedAssetId == cookedAssetId &&
      other.surface == surface &&
      other.menuCooked == menuCooked;

  @override
  int get hashCode =>
      Object.hash(shape, rawAssetId, cookedAssetId, surface, menuCooked);
}

/// Registered placement strategy key plus its parameters (e.g. `scatter`).
class PlacementSpec {
  const PlacementSpec({
    required this.strategy,
    this.params = const {},
    this.byIngredient = const {},
  });

  /// Default strategy for every ingredient of the category.
  final String strategy;
  final Map<String, num> params;

  /// Optional per-ingredient strategy (e.g. sauces drizzled in lines while
  /// fillings sit in a band). Empty keeps every ingredient on [strategy].
  final Map<String, String> byIngredient;

  /// The strategy key for [ingredientId].
  String strategyFor(String ingredientId) =>
      byIngredient[ingredientId] ?? strategy;

  factory PlacementSpec.fromJson(Json j) => PlacementSpec(
    strategy: req(j, 'strategy'),
    params: mapOf(j, 'params', (v) => v as num),
    byIngredient: mapOf(j, 'byIngredient', (v) => v as String),
  );

  Json toJson() => {
    'strategy': strategy,
    'params': params,
    if (byIngredient.isNotEmpty) 'byIngredient': byIngredient,
  };

  @override
  bool operator ==(Object other) =>
      other is PlacementSpec &&
      other.strategy == strategy &&
      mapEq(other.params, params) &&
      mapEq(other.byIngredient, byIngredient);

  @override
  int get hashCode =>
      Object.hash(strategy, mapHash(params), mapHash(byIngredient));
}

class CustomizationConstraints {
  const CustomizationConstraints({required this.maxQty});

  /// Upper bound on an ingredient's quantity. Exact semantics (total vs.
  /// extra above default) pending owner decision (OWNER_INPUTS #8).
  final int maxQty;

  factory CustomizationConstraints.fromJson(Json j) =>
      CustomizationConstraints(maxQty: req(j, 'maxQty'));

  Json toJson() => {'maxQty': maxQty};

  @override
  bool operator ==(Object other) =>
      other is CustomizationConstraints && other.maxQty == maxQty;

  @override
  int get hashCode => maxQty.hashCode;
}

/// Formalized as `StepSequence` in P1-A08.
class StepSpec {
  const StepSpec({required this.step, this.weight = 1, this.params = const {}});

  final String step;
  final double weight;
  final Map<String, Object?> params;

  factory StepSpec.fromJson(Json j) => StepSpec(
    step: req(j, 'step'),
    weight: opt<num>(j, 'weight')?.toDouble() ?? 1,
    params: mapOf(j, 'params', (v) => v),
  );

  Json toJson() => {'step': step, 'weight': weight, 'params': params};

  @override
  bool operator ==(Object other) =>
      other is StepSpec &&
      other.step == step &&
      other.weight == weight &&
      mapEq(other.params, params);

  @override
  int get hashCode => Object.hash(step, weight, mapHash(params));
}

/// Technical constraints an asset of a given kind must satisfy.
class AssetSpec {
  const AssetSpec({
    required this.formats,
    required this.maxBytes,
    required this.transparent,
  });

  final List<String> formats;
  final int maxBytes;
  final bool transparent;

  factory AssetSpec.fromJson(Json j) => AssetSpec(
    formats: strList(j, 'formats'),
    maxBytes: req(j, 'maxBytes'),
    transparent: req(j, 'transparent'),
  );

  Json toJson() => {
    'formats': formats,
    'maxBytes': maxBytes,
    'transparent': transparent,
  };

  @override
  bool operator ==(Object other) =>
      other is AssetSpec &&
      listEq(other.formats, formats) &&
      other.maxBytes == maxBytes &&
      other.transparent == transparent;

  @override
  int get hashCode =>
      Object.hash(Object.hashAll(formats), maxBytes, transparent);
}

/// Which registered motion profiles an ingredient uses when it is added or
/// removed. The profiles themselves are builder engine capabilities.
class IngredientMotion {
  const IngredientMotion({required this.enter, required this.exit});

  final String enter;
  final String exit;

  factory IngredientMotion.fromJson(Json j) =>
      IngredientMotion(enter: req(j, 'enter'), exit: req(j, 'exit'));

  Json toJson() => {'enter': enter, 'exit': exit};

  @override
  bool operator ==(Object other) =>
      other is IngredientMotion && other.enter == enter && other.exit == exit;

  @override
  int get hashCode => Object.hash(enter, exit);
}
