/// P1-A03: what the seed writes for one category, and what refuses it.
/// Pure: reads nothing and writes nothing (the script loads the files and
/// writes the documents), so it can be tested on its own.
library;

import 'package:category_definitions/category_definitions.dart';
import 'package:core/core.dart';

/// An ingredient record and the upload manifest of the category that holds
/// its images.
typedef IngredientRecord = ({
  Map<String, dynamic> json,
  Map<String, dynamic> manifest,
});

/// Everything the seed reads for one category.
class SeedSources {
  const SeedSources({
    required this.definition,
    required this.allDefinitions,
    required this.manifest,
    required this.animationManifest,
    required this.ingredientsFile,
    required this.ingredientRecords,
    required this.productsFile,
  });

  /// The category being seeded.
  final CategoryDefinition definition;

  /// Every category's definition (an asset lists each category using it).
  final List<CategoryDefinition> allDefinitions;

  /// The category's uploaded files (file name -> Cloudinary entry).
  final Map<String, dynamic> manifest;

  /// The shared animation files' upload manifest.
  final Map<String, dynamic> animationManifest;

  /// The category's own ingredients file.
  final Map<String, dynamic> ingredientsFile;

  /// Every category's ingredient records by id: an ingredient is defined
  /// once (in the file of the category that introduced it) and other
  /// categories reuse it by id, so prices and images keep one source.
  final Map<String, IngredientRecord> ingredientRecords;

  /// The products file.
  final Map<String, dynamic> productsFile;
}

/// The seed's result: the documents to write, or the problems refusing it.
class SeedPlan {
  const SeedPlan({
    required this.docs,
    required this.errors,
    required this.missingFinal,
    required this.isTemp,
  });

  /// Document path -> fields.
  final Map<String, Map<String, Object?>> docs;
  final List<String> errors;

  /// Products without a final image.
  final List<String> missingFinal;

  /// TEMP data: every document is marked `temp` (staging only).
  final bool isTemp;
}

/// Builds the documents for [sources], validating everything with the core
/// models first; any referenced asset missing is an error (fail-closed).
SeedPlan planSeed(SeedSources sources, {bool allowMissingFinal = false}) =>
    _SeedPlanner(sources).plan(allowMissingFinal: allowMissingFinal);

class _SeedPlanner {
  _SeedPlanner(this.s);

  final SeedSources s;
  final errors = <String>[];
  final docs = <String, Map<String, Object?>>{};

  CategoryDefinition get definition => s.definition;

  SeedPlan plan({required bool allowMissingFinal}) {
    _bases();
    final animationIds = _animationAssets();
    final ingredientIds = _ingredients();
    final missingFinal = _products(ingredientIds);
    // P1-A10: the definition itself must be valid against the catalog.
    final assetIds = {
      for (final f in s.manifest.keys) f.split('.').first,
      ...animationIds,
    };
    for (final i in validateDefinition(
      definition,
      assetIds: assetIds,
      ingredientIds: ingredientIds,
    )) {
      errors.add('definition: $i');
    }
    if (missingFinal.isNotEmpty && !allowMissingFinal) {
      errors.add(
        'missing final product images for: ${missingFinal.join(', ')} '
        '(pass --allow-missing-final-images for TEMP staging data)',
      );
    }
    docs['categoryContent/${definition.id}'] = CategoryContent(
      categoryId: definition.id,
      isVisible: true,
      displayOrder: (s.productsFile['categoryOrder'] as int?) ?? 0,
    ).toJson();
    final isTemp =
        s.ingredientsFile['temp'] == true || s.productsFile['temp'] == true;
    if (errors.isEmpty && isTemp) {
      for (final d in docs.values) {
        d['temp'] = true;
      }
    }
    return SeedPlan(
      docs: docs,
      errors: errors,
      missingFinal: missingFinal,
      isTemp: isTemp,
    );
  }

  /// Categories whose definition uses [assetId] (as a base, an option base,
  /// an animation image or an allowed ingredient's image).
  List<String> _usedBy(String assetId, {String? ingredientId}) => [
    for (final d in s.allDefinitions)
      if (d.base.rawAssetId == assetId ||
          d.base.cookedAssetId == assetId ||
          d.optionGroups.any(
            (g) => g.choices.any(
              (c) =>
                  c.base?.rawAssetId == assetId ||
                  c.base?.cookedAssetId == assetId,
            ),
          ) ||
          d.animation.any((s) => '${s.params['images']}'.contains(assetId)) ||
          (ingredientId != null &&
              d.allowedIngredientIds.contains(ingredientId)))
        d.id,
  ];

  Map<String, dynamic> _manifestEntry(String file) {
    final e = s.manifest[file];
    if (e == null) errors.add('asset file not uploaded: $file');
    return (e as Map<String, dynamic>?) ?? const {};
  }

  /// The category base, and the bases that replace it when an option is
  /// chosen.
  void _bases() {
    _base(definition.base.rawAssetId);
    for (final g in definition.optionGroups) {
      for (final c in g.choices) {
        if (c.base case final b?) _base(b.rawAssetId);
      }
    }
  }

  void _base(String id) {
    final e = _manifestEntry('$id.webp');
    docs['assets/$id'] = Asset(
      id: id,
      kind: 'base',
      name: id,
      publicId: '${e['publicId']}',
      secureUrl: '${e['secureUrl']}',
      version: (e['version'] as int?) ?? 0,
      layerOrder: 0,
      allowedCategoryIds: _usedBy(id),
    ).toJson();
  }

  /// Animation assets (e.g. oven layers). Files named <id>_<NN> are frames
  /// of one asset, kept in order as its variants. Returns every animation
  /// asset id, used by a category or not.
  Set<String> _animationAssets() {
    final groups = <String, List<String>>{};
    for (final f in s.animationManifest.keys.toList()..sort()) {
      final stem = f.split('.').first;
      final id = stem.replaceFirst(RegExp(r'_\d+$'), '');
      (groups[id] ??= []).add(f);
    }
    for (final g in groups.entries) {
      final users = _usedBy(g.key);
      if (users.isEmpty) continue; // Not used by any category.
      final entries = [
        for (final f in g.value) s.animationManifest[f] as Map<String, dynamic>,
      ];
      docs['assets/${g.key}'] = Asset(
        id: g.key,
        kind: 'animation',
        name: g.key,
        publicId: '${entries.first['publicId']}',
        secureUrl: '${entries.first['secureUrl']}',
        version: (entries.first['version'] as int?) ?? 0,
        variants: [for (final e in entries.skip(1)) '${e['secureUrl']}'],
        layerOrder: 0,
        allowedCategoryIds: users,
      ).toJson();
    }
    return groups.keys.toSet();
  }

  /// Ingredients and their assets: this category's own records, plus the
  /// ones it reuses from other categories (same record, same images).
  /// Returns the ids of those with a record.
  Set<String> _ingredients() {
    for (final raw in s.ingredientsFile['ingredients'] as List) {
      final id = (raw as Map<String, dynamic>)['id'] as String;
      if (!definition.allowedIngredientIds.contains(id)) {
        errors.add('ingredient $id not allowed by definition');
      }
    }
    final ids = <String>{};
    for (final id in definition.allowedIngredientIds) {
      final record = s.ingredientRecords[id];
      if (record == null) {
        errors.add('allowed ingredient $id has no ingredient record');
        continue;
      }
      ids.add(id);
      _ingredient(id, record);
    }
    return ids;
  }

  void _ingredient(String id, IngredientRecord record) {
    final ingredient = Ingredient.fromJson(record.json);
    final files = (record.json['assetFiles'] as List).cast<String>();
    if (files.isEmpty) errors.add('ingredient $id has no assets');
    final entries = <Map<String, dynamic>>[];
    for (final f in files) {
      if (record.manifest[f] case final Map<String, dynamic> e) {
        entries.add(e);
      } else {
        errors.add('asset file not uploaded: $f');
        entries.add(const <String, dynamic>{});
      }
    }
    if (entries.isEmpty) return;
    docs['assets/${ingredient.assetId}'] = Asset(
      id: ingredient.assetId,
      kind: 'ingredient',
      name: ingredient.name,
      publicId: '${entries.first['publicId']}',
      secureUrl: '${entries.first['secureUrl']}',
      version: (entries.first['version'] as int?) ?? 0,
      variants: [for (final e in entries.skip(1)) '${e['secureUrl']}'],
      // TEMP: uniform layer order until P1-B00 calibrates layering.
      layerOrder: 20,
      allowedCategoryIds: _usedBy(ingredient.assetId, ingredientId: id),
    ).toJson();
    docs['ingredients/${ingredient.id}'] = ingredient.toJson();
  }

  /// The products, checked against the definition and [ingredientIds].
  /// Returns the ids of those without a final image.
  List<String> _products(Set<String> ingredientIds) {
    final missingFinal = <String>[];
    for (final raw in s.productsFile['products'] as List) {
      final product = Product.fromJson(raw as Map<String, dynamic>);
      _checkProduct(product, ingredientIds);
      if (!s.manifest.containsKey('${product.imageAssetId}.webp')) {
        missingFinal.add(product.id);
      }
      docs['products/${product.id}'] = product.toJson();
    }
    return missingFinal;
  }

  void _checkProduct(Product product, Set<String> ingredientIds) {
    if (product.categoryId != definition.id) {
      errors.add('${product.id}: categoryId ${product.categoryId}');
    }
    for (final d in product.defaults) {
      if (!ingredientIds.contains(d.ingredientId)) {
        errors.add('${product.id}: unknown default ${d.ingredientId}');
      }
    }
    for (final sizeId in product.sizeDeltas.keys) {
      if (!definition.sizes.any((s) => s.id == sizeId)) {
        errors.add('${product.id}: unknown size $sizeId');
      }
    }
    final group = product.groupId;
    if (group != null && !definition.productGroups.any((g) => g.id == group)) {
      errors.add('${product.id}: unknown group $group');
    }
  }
}
