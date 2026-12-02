import 'package:category_definitions/category_definitions.dart';
import 'package:core/core.dart';

import '../../assets/domain/asset_versions.dart';
import '../../audit/domain/audited_writer.dart';
import '../../auth/domain/admin_access.dart';
import 'draft.dart';

/// The live catalog a publish checks drafts against.
class CatalogSnapshot {
  const CatalogSnapshot({
    this.products = const [],
    this.ingredients = const {},
    this.assets = const {},
    this.definitions = const {},
  });

  final List<Product> products;
  final Map<String, Ingredient> ingredients;
  final Map<String, Asset> assets;
  final Map<String, CategoryDefinition> definitions;
}

/// How drafts of one kind find their live record and are checked before a
/// publish, like a save. A new draft kind adds its rules to [draftRules].
abstract interface class DraftKindRules {
  /// The live record [id], as stored, or null when there is none.
  Json? live(CatalogSnapshot catalog, String id);

  /// Why [after] cannot be published (validator paths), empty when it can.
  /// Throws when [after] does not read.
  List<String> problems(CatalogSnapshot catalog, Json after);
}

class ProductDraftRules implements DraftKindRules {
  const ProductDraftRules();

  @override
  Json? live(CatalogSnapshot catalog, String id) =>
      catalog.products.where((p) => p.id == id).firstOrNull?.toJson();

  @override
  List<String> problems(CatalogSnapshot catalog, Json after) {
    final p = Product.fromJson(after);
    final def = catalog.definitions[p.categoryId];
    if (def == null) return const ['categoryId'];
    return [
      for (final i in validateProduct(
        p,
        def,
        ingredientIds: catalog.ingredients.keys.toSet(),
      ))
        i.path,
    ];
  }
}

class IngredientDraftRules implements DraftKindRules {
  const IngredientDraftRules();

  @override
  Json? live(CatalogSnapshot catalog, String id) =>
      catalog.ingredients[id]?.toJson();

  @override
  List<String> problems(CatalogSnapshot catalog, Json after) => [
    for (final i in validateIngredient(
      Ingredient.fromJson(after),
      ingredientAssets: {
        for (final e in catalog.assets.entries)
          if (e.value.kind == ingredientImageKind) e.key,
      },
    ))
      i.path,
  ];
}

const draftRules = <DraftKind, DraftKindRules>{
  DraftKind.product: ProductDraftRules(),
  DraftKind.ingredient: IngredientDraftRules(),
};

/// The live record [draft] applies to.
Json? liveRecordOf(Draft draft, CatalogSnapshot catalog) =>
    draftRules[draft.kind]!.live(catalog, draft.recordId);

/// Why [after] (the record [draft] would publish) cannot be published.
List<String> publishProblems(Draft draft, Json after, CatalogSnapshot catalog) {
  try {
    return draftRules[draft.kind]!.problems(catalog, after);
  } on Object {
    return const ['format'];
  }
}

/// What a publish did: how many drafts went live, and the names of those
/// that did not.
typedef PublishResult = ({int published, List<String> failed});

/// Publishes drafts (P3-09): each is applied on top of its live record,
/// checked like a save, and written audited with the draft dropped in the
/// same write. One that fails does not stop the rest.
class DraftPublisher {
  const DraftPublisher(this._writer);

  final AuditedWriter _writer;

  Future<PublishResult> publish(
    Granted who,
    List<Draft> drafts,
    CatalogSnapshot catalog,
  ) async {
    var published = 0;
    final failed = <String>[];
    for (final d in drafts) {
      final live = liveRecordOf(d, catalog);
      final after = d.applyTo(live);
      final name = '${after['name'] ?? d.recordId}';
      if (publishProblems(d, after, catalog).isNotEmpty) {
        failed.add(name);
        continue;
      }
      try {
        await _writer.write(
          who: who,
          action: d.kind.auditAction,
          path: d.target,
          before: live,
          after: after,
          alsoDelete: 'drafts/${d.id}',
        );
        published++;
      } on Object {
        failed.add(name);
      }
    }
    return (published: published, failed: failed);
  }
}
