import 'package:core/core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:storefront/core/strings/app_strings.dart';
import 'package:storefront/features/builder/presentation/builder_screen.dart';
import 'package:storefront/features/cart/presentation/cart_providers.dart';
import 'package:storefront/features/menu/domain/menu.dart';
import 'package:storefront/features/menu/presentation/menu_providers.dart';

import '../cart/cart_test.dart' show ing;

// TEMP fixtures, not owner data. Screens proposal a: the changes line, the
// size price differences and reset beside the price.
const _def = CategoryDefinition(
  id: 'cat',
  definitionVersion: 1,
  name: 'C',
  base: BaseSpec(shape: 'circle', rawAssetId: 'base'),
  allowedIngredientIds: ['cheese', 'olive', 'pepper'],
  placement: PlacementSpec(strategy: 'scatter'),
  constraints: CustomizationConstraints(maxQty: 2),
  sizes: [
    SizeOption(id: 's', name: 'S', names: {'en': 'Small', 'ar': 'صغير'}),
    SizeOption(id: 'm', name: 'M', names: {'en': 'Medium', 'ar': 'وسط'}),
  ],
  optionGroups: [],
  animation: [StepSpec(step: 'Oven')],
  assetSpecs: {},
);

const _product = Product(
  id: 'p1',
  categoryId: 'cat',
  name: 'P',
  description: 'desc',
  basePrice: 10000,
  imageAssetId: 'final_p1',
  isAvailable: true,
  sizeDeltas: {'m': 6000},
  defaults: [
    ProductIngredient(ingredientId: 'cheese', qty: 1, removable: false),
    ProductIngredient(ingredientId: 'olive', qty: 1, removable: true),
  ],
);

Asset _asset(String id, String kind) => Asset(
  id: id,
  kind: kind,
  name: id,
  publicId: id,
  secureUrl: 'https://example.test/$id.png',
  version: 1,
  layerOrder: kind == 'base' ? 0 : 20,
  allowedCategoryIds: const ['cat'],
);

Future<void> _open(WidgetTester tester) async {
  SharedPreferences.setMockInitialValues({});
  final prefs = await SharedPreferences.getInstance();
  final ids = ['cheese', 'olive', 'pepper'];
  final menu = Menu.assemble(
    definitions: {'cat': _def},
    contents: const [
      CategoryContent(categoryId: 'cat', isVisible: true, displayOrder: 0),
    ],
    products: const [_product],
    ingredients: [for (final id in ids) ing(id)],
    assets: [
      _asset('base', 'base'),
      for (final id in ids) _asset('a_$id', 'ingredient'),
    ],
  );
  await tester.binding.setSurfaceSize(const Size(1200, 2400));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        menuProvider.overrideWith((ref) async => menu),
        sharedPreferencesProvider.overrideWithValue(prefs),
      ],
      child: const MaterialApp(home: BuilderScreen(productId: 'p1')),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  tearDown(() => AppStrings.current = AppLanguage.en);

  testWidgets('size chips show their price difference', (tester) async {
    await _open(tester);
    expect(
      find.text(AppStrings.choiceWithExtra('Medium', 6000)),
      findsOneWidget,
    );
    // Small costs nothing more: its name alone, in the selector and as
    // the chosen size in the changes line.
    expect(find.text('Small'), findsNWidgets(2));

    await tester.tap(find.text(AppStrings.choiceWithExtra('Medium', 6000)));
    await tester.pumpAndSettle();
    expect(find.text('Medium'), findsOneWidget, reason: 'changes line');
    expect(find.text(AppStrings.price(16000)), findsOneWidget);
  });

  testWidgets('extras and removals show as chips, reset beside the price', (
    tester,
  ) async {
    await _open(tester);
    expect(find.text(AppStrings.reset), findsNothing);

    await tester.tap(find.text('n_olive'));
    await tester.pumpAndSettle();
    expect(find.text('+ n_olive'), findsOneWidget);
    await tester.tap(find.text('n_olive'));
    await tester.pumpAndSettle();
    expect(find.text('+ n_olive ×2'), findsOneWidget);

    final reset = find.text(AppStrings.reset);
    expect(reset, findsOneWidget);
    final price = find.text(AppStrings.price(13000));
    expect(
      (tester.getCenter(reset).dy - tester.getCenter(price).dy).abs(),
      lessThan(20),
      reason: 'reset sits on the price row',
    );
    expect(
      tester
          .getSize(find.ancestor(of: reset, matching: find.byType(TextButton)))
          .height,
      greaterThanOrEqualTo(44),
    );

    await tester.tap(reset);
    await tester.pumpAndSettle();
    expect(find.text('+ n_olive ×2'), findsNothing);
    expect(find.text(AppStrings.reset), findsNothing);

    await tester.tap(find.text('−'));
    await tester.pumpAndSettle();
    expect(find.text('${AppStrings.without} n_olive'), findsOneWidget);
    expect(find.text(AppStrings.reset), findsOneWidget);
  });

  testWidgets('the changes line speaks Arabic too', (tester) async {
    AppStrings.current = AppLanguage.ar;
    await _open(tester);
    await tester.tap(find.text('−'));
    await tester.pumpAndSettle();
    expect(find.text('بدون n_olive'), findsOneWidget);
    expect(find.text('إعادة الضبط'), findsOneWidget);
    expect(find.text(AppStrings.choiceWithExtra('وسط', 6000)), findsOneWidget);
  });
}
