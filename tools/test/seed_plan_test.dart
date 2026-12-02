import 'package:core/core.dart';
import 'package:menova_tools/firestore_rest.dart';
import 'package:menova_tools/seed_plan.dart';
import 'package:test/test.dart';

/// The seed's validation and what it writes, without files or a network.
void main() {
  // TEMP fixtures, not owner data.
  const definition = CategoryDefinition(
    id: 'cat',
    definitionVersion: 1,
    name: 'TEMP',
    base: BaseSpec(shape: 'circle', rawAssetId: 'base_cat'),
    allowedIngredientIds: ['cheese'],
    placement: PlacementSpec(strategy: 'scatter'),
    constraints: CustomizationConstraints(maxQty: 2),
    sizes: [SizeOption(id: 'm', name: 'M')],
    optionGroups: [],
    animation: [
      StepSpec(
        step: 'Swap',
        params: {
          'images': {'steam': 'steam'},
        },
      ),
    ],
    assetSpecs: {},
  );
  const uploaded = {'publicId': 'p', 'secureUrl': 'https://x/p', 'version': 3};

  SeedSources sources({
    Map<String, dynamic>? manifest,
    List<Map<String, dynamic>>? products,
    bool temp = false,
  }) => SeedSources(
    definition: definition,
    allDefinitions: [definition],
    manifest:
        manifest ??
        {
          'base_cat.webp': uploaded,
          'cheese_a.webp': uploaded,
          'final_margherita.webp': uploaded,
        },
    animationManifest: const {
      'steam_01.webp': uploaded,
      'unused.webp': uploaded,
    },
    ingredientsFile: {
      'temp': temp,
      'ingredients': [
        {'id': 'cheese'},
      ],
    },
    ingredientRecords: {
      'cheese': (
        json: {
          'id': 'cheese',
          'name': 'Cheese',
          'assetId': 'cheese',
          'extraPrice': 1500,
          'isAvailable': true,
          'assetFiles': ['cheese_a.webp'],
        },
        manifest: {'cheese_a.webp': uploaded},
      ),
    },
    productsFile: {
      'products':
          products ??
          [
            {
              'id': 'margherita',
              'categoryId': 'cat',
              'name': 'Margherita',
              'basePrice': 10000,
              'isAvailable': true,
              'imageAssetId': 'final_margherita',
              'defaults': [
                {'ingredientId': 'cheese', 'qty': 1, 'removable': true},
              ],
            },
          ],
    },
  );

  test('a valid category gives every document, in write order', () {
    final plan = planSeed(sources());
    expect(plan.errors, isEmpty);
    expect(plan.docs.keys, [
      'assets/base_cat',
      'assets/steam',
      'assets/cheese',
      'ingredients/cheese',
      'products/margherita',
      'categoryContent/cat',
    ]);
    expect(plan.docs['assets/base_cat']!['allowedCategoryIds'], ['cat']);
    expect(plan.isTemp, isFalse);
  });

  test('TEMP data marks every document', () {
    final plan = planSeed(sources(temp: true));
    expect(plan.isTemp, isTrue);
    expect(plan.docs.values.every((d) => d['temp'] == true), isTrue);
  });

  test('a missing asset or an unknown default refuses the seed', () {
    final plan = planSeed(
      sources(
        manifest: const {},
        products: [
          {
            'id': 'odd',
            'categoryId': 'cat',
            'name': 'Odd',
            'basePrice': 10000,
            'isAvailable': true,
            'imageAssetId': 'final_odd',
            'defaults': [
              {'ingredientId': 'olive', 'qty': 1, 'removable': true},
            ],
          },
        ],
      ),
    );
    expect(plan.errors, contains('asset file not uploaded: base_cat.webp'));
    expect(plan.errors, contains('odd: unknown default olive'));
    expect(
      plan.errors.last,
      startsWith('missing final product images for: odd'),
    );
  });

  test('missing final images are allowed when asked', () {
    final plan = planSeed(
      sources(manifest: {'base_cat.webp': uploaded}),
      allowMissingFinal: true,
    );
    expect(plan.errors, isEmpty);
    expect(plan.missingFinal, ['margherita']);
  });

  test('documents the admin edited are kept', () async {
    final docs = <String, Map<String, Object?>>{
      'products/a': {},
      'products/b': {},
      'assets/a': {},
    };
    await keepAdminEdits(
      _FakeStore({
        'products': {'a', 'gone'},
      }),
      docs,
      ['products', 'assets'],
    );
    expect(docs.keys, ['products/b', 'assets/a']);
  });
}

class _FakeStore implements SeedStore {
  _FakeStore(this.edited);

  final Map<String, Set<String>> edited;

  @override
  Future<Set<String>> adminEditedIds(String collection) async =>
      edited[collection] ?? const {};

  @override
  Future<void> writeAll(Map<String, Map<String, Object?>> docs) async {}
}
