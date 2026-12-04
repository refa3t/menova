import 'package:core/core.dart';

import 'issues.dart';

/// Validates a category definition. Registries and catalogs are passed in by
/// the caller, so this package never depends on the engines (ARC-03). A null
/// argument skips the checks that need it.
List<DefinitionIssue> validateDefinition(
  CategoryDefinition d, {
  Set<String>? placementStrategies,
  Set<String>? animationSteps,
  Set<String>? enterProfiles,
  Set<String>? exitProfiles,
  Set<String>? assetIds,
  Set<String>? ingredientIds,
}) => (_DefinitionValidator(
  d,
  placementStrategies: placementStrategies,
  animationSteps: animationSteps,
  enterProfiles: enterProfiles,
  exitProfiles: exitProfiles,
  assetIds: assetIds,
  ingredientIds: ingredientIds,
)..run()).log.issues;

/// One run of [validateDefinition]: each part of the definition is checked
/// by its own method, in the order the issues are reported.
class _DefinitionValidator {
  _DefinitionValidator(
    this.d, {
    this.placementStrategies,
    this.animationSteps,
    this.enterProfiles,
    this.exitProfiles,
    this.assetIds,
    this.ingredientIds,
  }) : allowed = d.allowedIngredientIds.toSet();

  final CategoryDefinition d;
  final Set<String>? placementStrategies;
  final Set<String>? animationSteps;
  final Set<String>? enterProfiles;
  final Set<String>? exitProfiles;
  final Set<String>? assetIds;
  final Set<String>? ingredientIds;

  /// The ingredients the category allows.
  final Set<String> allowed;

  final log = IssueLog();

  void run() {
    if (d.id.isEmpty) log.add('id', 'must not be empty');
    if (d.definitionVersion < 1) log.add('definitionVersion', 'must be >= 1');
    _base('base', d.base);
    _placement();
    _animation();
    _ingredients();
    _ingredientMotion();
    final productGroupIds = _productGroups();
    _addOnGroups(productGroupIds);
    _limits();
    _optionGroups();
    _assetSpecs();
  }

  void _base(String path, BaseSpec b) {
    if (!(b.surface > 0 && b.surface <= 1)) {
      log.add('$path.surface', 'must be in (0, 1]');
    }
    if (b.menuCooked && b.cookedAssetId == null) {
      log.add('$path.menuCooked', 'needs a cookedAssetId');
    }
    final assets = assetIds;
    if (assets == null) return;
    if (!assets.contains(b.rawAssetId)) {
      log.add('$path.rawAssetId', 'unknown asset "${b.rawAssetId}"');
    }
    final cooked = b.cookedAssetId;
    if (cooked != null && !assets.contains(cooked)) {
      log.add('$path.cookedAssetId', 'unknown asset "$cooked"');
    }
  }

  /// [key] is a registered extension point, when the registry is known.
  bool _unregistered(Set<String>? registry, String key) =>
      registry != null && !registry.contains(key);

  void _placement() {
    if (_unregistered(placementStrategies, d.placement.strategy)) {
      log.add('placement.strategy', 'unregistered "${d.placement.strategy}"');
    }
    for (final e in d.placement.byIngredient.entries) {
      final path = 'placement.byIngredient.${e.key}';
      if (!d.allowedIngredientIds.contains(e.key)) {
        log.add(path, 'ingredient not allowed by the category');
      }
      if (_unregistered(placementStrategies, e.value)) {
        log.add(path, 'unregistered "${e.value}"');
      }
    }
    // No param is negative. The area the pieces fill must also have a size:
    // a 0 band lays every piece on one line, and a 0 radius divides by 0.
    for (final e in d.placement.params.entries) {
      final path = 'placement.params.${e.key}';
      if (_areaParams.contains(e.key.split(':').first)) {
        if (!(e.value > 0)) log.add(path, 'must be > 0');
      } else if (e.value < 0) {
        log.add(path, 'must be >= 0');
      }
    }
  }

  void _animation() {
    if (d.animation.isEmpty) {
      log.add('animation', 'must have at least one step');
    }
    for (final (i, s) in d.animation.indexed) {
      if (_unregistered(animationSteps, s.step)) {
        log.add('animation[$i].step', 'unregistered "${s.step}"');
      }
      if (s.weight <= 0) log.add('animation[$i].weight', 'must be > 0');
      final images = s.params['images'];
      final assets = assetIds;
      if (assets == null || images is! Map) continue;
      for (final e in images.entries) {
        if (!assets.contains(e.value)) {
          log.add(
            'animation[$i].params.images.${e.key}',
            'unknown asset "${e.value}"',
          );
        }
      }
    }
  }

  void _ingredients() {
    if (allowed.length != d.allowedIngredientIds.length) {
      log.add('allowedIngredientIds', 'contains duplicates');
    }
    if (ingredientIds case final defined?) {
      for (final id in allowed.difference(defined)) {
        log.add('allowedIngredientIds', 'ingredient "$id" is not defined');
      }
    }
    for (final id in d.layerOverrides.keys) {
      if (!allowed.contains(id)) {
        log.add('layerOverrides.$id', 'ingredient is not allowed');
      }
    }
  }

  void _ingredientMotion() {
    for (final e in d.ingredientMotion.entries) {
      final path = 'ingredientMotion.${e.key}';
      if (!allowed.contains(e.key)) log.add(path, 'ingredient is not allowed');
      if (_unregistered(enterProfiles, e.value.enter)) {
        log.add('$path.enter', 'unregistered "${e.value.enter}"');
      }
      if (_unregistered(exitProfiles, e.value.exit)) {
        log.add('$path.exit', 'unregistered "${e.value.exit}"');
      }
    }
  }

  /// The product groups' ids.
  Set<String> _productGroups() {
    final ids = <String>{};
    for (final (i, g) in d.productGroups.indexed) {
      final path = 'productGroups[$i]';
      if (!ids.add(g.id)) log.add('$path.id', 'duplicate "${g.id}"');
      log.requireName(g.name, g.names, prefix: '$path.');
    }
    return ids;
  }

  void _addOnGroups(Set<String> productGroupIds) {
    final ids = <String>{};
    for (final (i, g) in d.addOnGroups.indexed) {
      final path = 'addOnGroups[$i]';
      if (!ids.add(g.id)) log.add('$path.id', 'duplicate "${g.id}"');
      log.requireName(g.name, g.names, prefix: '$path.');
      if (g.ingredientIds.isEmpty) {
        log.add('$path.ingredientIds', 'must not be empty');
      }
      _addOnIngredients(i, g);
      for (final id in g.productGroupIds) {
        if (!productGroupIds.contains(id)) {
          log.add('$path.productGroupIds', 'unknown product group "$id"');
        }
      }
    }
  }

  /// One ingredient has one quantity, so a product shows it on one tile:
  /// once per group, and in no other group offered to the same products.
  void _addOnIngredients(int i, AddOnGroup g) {
    final path = 'addOnGroups[$i]';
    final listed = <String>{};
    for (final (k, id) in g.ingredientIds.indexed) {
      if (!allowed.contains(id)) {
        log.add('$path.ingredientIds', 'ingredient "$id" is not allowed');
      }
      if (!listed.add(id)) {
        log.add('$path.ingredientIds[$k]', 'duplicate "$id"');
        continue;
      }
      for (final (h, earlier) in d.addOnGroups.take(i).indexed) {
        if (_offeredTogether(earlier, g) &&
            earlier.ingredientIds.contains(id)) {
          log.add(
            '$path.ingredientIds[$k]',
            '"$id" is also in addOnGroups[$h] ("${earlier.id}"); a product '
                'offered both would show it twice',
          );
          break;
        }
      }
    }
  }

  void _limits() {
    if (d.constraints.maxQty < 1) log.add('constraints.maxQty', 'must be >= 1');
    final sizeIds = <String>{};
    for (final (i, s) in d.sizes.indexed) {
      if (!sizeIds.add(s.id)) log.add('sizes[$i].id', 'duplicate "${s.id}"');
      if (s.scale <= 0) log.add('sizes[$i].scale', 'must be > 0');
    }
  }

  void _optionGroups() {
    final groupIds = <String>{};
    for (final (i, g) in d.optionGroups.indexed) {
      final path = 'optionGroups[$i]';
      if (!groupIds.add(g.id)) log.add('$path.id', 'duplicate "${g.id}"');
      if (g.choices.isEmpty) log.add('$path.choices', 'must not be empty');
      final choiceIds = <String>{};
      for (final (j, c) in g.choices.indexed) {
        if (!choiceIds.add(c.id)) {
          log.add('$path.choices[$j].id', 'duplicate "${c.id}"');
        }
        if (c.base case final b?) _base('$path.choices[$j].base', b);
      }
      if (!choiceIds.contains(g.defaultChoiceId)) {
        log.add('$path.defaultChoiceId', 'not one of the choices');
      }
    }
  }

  void _assetSpecs() {
    for (final e in d.assetSpecs.entries) {
      if (e.value.maxBytes <= 0) {
        log.add('assetSpecs.${e.key}.maxBytes', 'must be > 0');
      }
      if (e.value.formats.isEmpty) {
        log.add('assetSpecs.${e.key}.formats', 'must not be empty');
      }
    }
  }
}

/// Placement params sizing the area the pieces fill, as a key or in its
/// per-ingredient form `key:<ingredientId>`.
const _areaParams = {'radius', 'bandWidth'};

/// Whether some product is offered both [a] and [b]. A group without
/// product groups is offered to every product.
bool _offeredTogether(AddOnGroup a, AddOnGroup b) =>
    a.productGroupIds.isEmpty ||
    b.productGroupIds.isEmpty ||
    a.productGroupIds.any(b.productGroupIds.contains);
