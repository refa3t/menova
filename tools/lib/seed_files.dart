/// Reads a category's seed sources from the repository (run from tools/).
library;

import 'dart:convert';
import 'dart:io';

import 'package:core/core.dart';

import 'seed_plan.dart';

/// The sources for seeding [category] with the products in [productsPath].
SeedSources readSeedSources(String category, String productsPath) {
  final allDefinitions = [
    for (final f in Directory('../definitions').listSync().whereType<File>())
      if (f.path.endsWith('.json') && !f.path.endsWith('.temp.json'))
        CategoryDefinition.fromJson(
          jsonDecode(f.readAsStringSync()) as Map<String, dynamic>,
        ),
  ];
  final animationFile = File(
    '../assets_src/animation/cloudinary_manifest.json',
  );
  return SeedSources(
    definition: CategoryDefinition.fromJson(
      readJson('../definitions/$category.json'),
    ),
    allDefinitions: allDefinitions,
    manifest: readJson('../assets_src/$category/cloudinary_manifest.json'),
    animationManifest: animationFile.existsSync()
        ? jsonDecode(animationFile.readAsStringSync()) as Map<String, dynamic>
        : <String, dynamic>{},
    ingredientsFile: readJson('seed/${category}_ingredients.json'),
    ingredientRecords: _ingredientRecords(allDefinitions),
    productsFile: readJson(productsPath),
  );
}

/// Every category's ingredient records by id, with the manifest of the
/// category that holds their images.
Map<String, IngredientRecord> _ingredientRecords(
  List<CategoryDefinition> definitions,
) {
  final records = <String, IngredientRecord>{};
  for (final d in definitions) {
    final file = File('seed/${d.id}_ingredients.json');
    final folder = File('../assets_src/${d.id}/cloudinary_manifest.json');
    if (!file.existsSync() || !folder.existsSync()) continue;
    final m = jsonDecode(folder.readAsStringSync()) as Map<String, dynamic>;
    final ingredients =
        (jsonDecode(file.readAsStringSync())
                as Map<String, dynamic>)['ingredients']
            as List;
    for (final raw in ingredients) {
      final json = raw as Map<String, dynamic>;
      records[json['id'] as String] = (json: json, manifest: m);
    }
  }
  return records;
}

/// A JSON object file.
Map<String, dynamic> readJson(String path) =>
    jsonDecode(File(path).readAsStringSync()) as Map<String, dynamic>;
