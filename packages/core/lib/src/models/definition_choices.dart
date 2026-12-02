import 'definition_specs.dart';
import 'json.dart';

/// A size the category supports. Price deltas live on the product.
class SizeOption {
  const SizeOption({
    required this.id,
    required this.name,
    this.names = const {},
    this.scale = 1,
  });

  final String id;
  final String name;

  /// Display names by language code ('en', 'ar'); [name] is the
  /// fallback (and the name frozen into orders for the kitchen).
  final Map<String, String> names;

  /// Visual scale of the canvas for this size.
  final double scale;

  factory SizeOption.fromJson(Json j) => SizeOption(
    id: req(j, 'id'),
    name: req(j, 'name'),
    names: namesOf(j),
    scale: opt<num>(j, 'scale')?.toDouble() ?? 1,
  );

  Json toJson() => {'id': id, 'name': name, 'names': names, 'scale': scale};

  @override
  bool operator ==(Object other) =>
      other is SizeOption &&
      other.id == id &&
      other.name == name &&
      mapEq(other.names, names) &&
      other.scale == scale;

  @override
  int get hashCode => Object.hash(id, name, mapHash(names), scale);
}

/// Generic option group (dough is just one instance). Price deltas live on
/// the product, keyed by choice id.
class OptionGroup {
  const OptionGroup({
    required this.id,
    required this.name,
    this.names = const {},
    required this.choices,
    required this.defaultChoiceId,
  });

  final String id;
  final String name;

  /// Display names by language code ('en', 'ar'); [name] is the
  /// fallback (and the name frozen into orders for the kitchen).
  final Map<String, String> names;
  final List<OptionChoice> choices;
  final String defaultChoiceId;

  factory OptionGroup.fromJson(Json j) => OptionGroup(
    id: req(j, 'id'),
    name: req(j, 'name'),
    names: namesOf(j),
    choices: reqList(j, 'choices', OptionChoice.fromJson),
    defaultChoiceId: req(j, 'defaultChoiceId'),
  );

  Json toJson() => {
    'id': id,
    'name': name,
    'names': names,
    'choices': [for (final c in choices) c.toJson()],
    'defaultChoiceId': defaultChoiceId,
  };

  @override
  bool operator ==(Object other) =>
      other is OptionGroup &&
      other.id == id &&
      other.name == name &&
      mapEq(other.names, names) &&
      listEq(other.choices, choices) &&
      other.defaultChoiceId == defaultChoiceId;

  @override
  int get hashCode => Object.hash(
    id,
    name,
    mapHash(names),
    Object.hashAll(choices),
    defaultChoiceId,
  );
}

class OptionChoice {
  const OptionChoice({
    required this.id,
    required this.name,
    this.names = const {},
    this.base,
  });

  final String id;
  final String name;

  /// Display names by language code ('en', 'ar'); [name] is the
  /// fallback (and the name frozen into orders for the kitchen).
  final Map<String, String> names;

  /// Replaces the category base when chosen (e.g. a different dough).
  final BaseSpec? base;

  factory OptionChoice.fromJson(Json j) => OptionChoice(
    id: req(j, 'id'),
    name: req(j, 'name'),
    names: namesOf(j),
    base: j['base'] == null ? null : BaseSpec.fromJson(j['base'] as Json),
  );

  Json toJson() => {
    'id': id,
    'name': name,
    'names': names,
    if (base != null) 'base': base!.toJson(),
  };

  @override
  bool operator ==(Object other) =>
      other is OptionChoice &&
      other.id == id &&
      other.name == name &&
      mapEq(other.names, names) &&
      other.base == base;

  @override
  int get hashCode => Object.hash(id, name, mapHash(names), base);
}

/// A named group of products inside a category, in display order.
class ProductGroup {
  const ProductGroup({
    required this.id,
    required this.name,
    this.names = const {},
  });

  final String id;
  final String name;

  /// Display names by language code ('en', 'ar'); [name] is the
  /// fallback (and the name frozen into orders for the kitchen).
  final Map<String, String> names;

  factory ProductGroup.fromJson(Json j) =>
      ProductGroup(id: req(j, 'id'), name: req(j, 'name'), names: namesOf(j));

  Json toJson() => {'id': id, 'name': name, 'names': names};

  @override
  bool operator ==(Object other) =>
      other is ProductGroup &&
      other.id == id &&
      other.name == name &&
      mapEq(other.names, names);

  @override
  int get hashCode => Object.hash(id, name, mapHash(names));
}

/// Ingredients offered as extras in a section of their own (e.g. sauces),
/// to every product of the category or only to some product groups.
class AddOnGroup {
  const AddOnGroup({
    required this.id,
    required this.name,
    this.names = const {},
    required this.ingredientIds,
    this.productGroupIds = const [],
  });

  final String id;
  final String name;

  /// Display names by language code ('en', 'ar'); [name] is the fallback.
  final Map<String, String> names;

  /// In display order; each must be allowed by the category and listed once
  /// among all the groups a product is offered (one tile per quantity).
  final List<String> ingredientIds;

  /// The product groups offered this group. Empty means every product.
  final List<String> productGroupIds;

  factory AddOnGroup.fromJson(Json j) => AddOnGroup(
    id: req(j, 'id'),
    name: req(j, 'name'),
    names: namesOf(j),
    ingredientIds: strList(j, 'ingredientIds'),
    productGroupIds: strList(j, 'productGroupIds'),
  );

  Json toJson() => {
    'id': id,
    'name': name,
    'names': names,
    'ingredientIds': ingredientIds,
    if (productGroupIds.isNotEmpty) 'productGroupIds': productGroupIds,
  };

  @override
  bool operator ==(Object other) =>
      other is AddOnGroup &&
      other.id == id &&
      other.name == name &&
      mapEq(other.names, names) &&
      listEq(other.ingredientIds, ingredientIds) &&
      listEq(other.productGroupIds, productGroupIds);

  @override
  int get hashCode => Object.hash(
    id,
    name,
    mapHash(names),
    Object.hashAll(ingredientIds),
    Object.hashAll(productGroupIds),
  );
}
