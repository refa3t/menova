import 'package:admin/features/catalog/domain/catalog_check.dart';
import 'package:core/core.dart';
import 'package:flutter_test/flutter_test.dart';

// TEMP fixtures, not owner data.
Product product(String id, {bool available = true, bool removable = false}) =>
    Product(
      id: id,
      categoryId: 'cat',
      name: id,
      description: '',
      basePrice: 13000,
      imageAssetId: 'final_$id',
      defaults: [
        ProductIngredient(ingredientId: 'cheese', qty: 1, removable: removable),
      ],
      isAvailable: available,
    );

Ingredient cheese({bool available = true, int? until}) => Ingredient(
  id: 'cheese',
  name: 'Cheese',
  names: const {'ar': 'جبنة'},
  assetId: 'a_cheese',
  extraPrice: 1500,
  isAvailable: available,
  unavailableUntil: until,
);

void main() {
  final now = DateTime(2026, 12, 2, 20);

  test('lists products on sale whose essential ingredient is stopped', () {
    final stops = essentialStops(
      [
        product('margherita'),
        product('optional', removable: true),
        product('off', available: false),
      ],
      {'cheese': cheese(available: false)},
      now,
    );
    expect([for (final s in stops) s.product.id], ['margherita']);
    expect(stops.single.ingredientIds, ['cheese']);
    expect(ingredientNames(stops.single.ingredientIds, {'cheese': cheese()}), [
      'جبنة',
    ]);
  });

  test('nothing to report while the ingredient is on, or back', () {
    expect(essentialStops([product('m')], {'cheese': cheese()}, now), isEmpty);
    final until = DateTime(2026, 12, 3, 4).millisecondsSinceEpoch;
    final stopped = {'cheese': cheese(until: until)};
    expect(essentialStops([product('m')], stopped, now), hasLength(1));
    expect(
      essentialStops([product('m')], stopped, DateTime(2026, 12, 3, 5)),
      isEmpty,
    );
  });
}
