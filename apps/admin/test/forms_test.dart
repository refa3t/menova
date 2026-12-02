import 'package:admin/core/strings/app_strings.dart';
import 'package:admin/features/catalog/domain/ingredient_form.dart';
import 'package:admin/features/catalog/domain/product_form.dart';
import 'package:admin/features/catalog/domain/store_settings_form.dart';
import 'package:admin/features/drafts/domain/draft.dart';
import 'package:admin/features/offers/domain/offer_form.dart';
import 'package:admin/features/offers/domain/offer_list.dart';
import 'package:category_definitions/category_definitions.dart';
import 'package:core/core.dart';
import 'package:flutter_test/flutter_test.dart';

import 'catalog_filters_test.dart' show ingredient, product;

void main() {
  group('product form', () {
    final def = loadBundledDefinitions().definitions.values.first;
    final ingredientId = def.allowedIngredientIds.first;

    ProductFormInput input({
      String nameAr = 'سوبر',
      String nameEn = 'Super Supreme',
      String basePrice = '130',
      String displayOrder = '3',
      int? until,
    }) => ProductFormInput(
      nameAr: nameAr,
      nameEn: nameEn,
      description: ' TEMP ',
      basePrice: basePrice,
      displayOrder: displayOrder,
      sizeDeltas: {for (final s in def.sizes) s.id: '50'},
      optionDeltas: {
        for (final g in def.optionGroups)
          for (final c in g.choices) c.id: '0',
      },
      defaults: [
        ProductIngredient(ingredientId: ingredientId, qty: 1, removable: true),
      ],
      groupId: productGroupRequired(def) ? def.productGroups.first.id : null,
      isAvailable: true,
      unavailableUntil: until,
    );

    test('a new product gets a fresh id and the typed values', () {
      final r = buildProduct(
        input: input(until: 42),
        def: def,
        original: null,
        takenIds: {'${def.id}_super_supreme'},
        ingredientIds: {ingredientId},
      );
      expect(r.issues, isEmpty);
      final p = r.product!;
      expect(p.id, '${def.id}_super_supreme_2');
      expect(p.imageAssetId, 'final_${p.id}');
      expect(p.names, {'ar': 'سوبر', 'en': 'Super Supreme'});
      expect(p.description, 'TEMP');
      expect(p.basePrice, 13000);
      expect(p.displayOrder, 3);
      expect(p.unavailableUntil, 42);
      for (final s in def.sizes) {
        expect(p.sizeDeltas[s.id], 5000);
      }
    });

    test('unreadable numbers are reported on their fields', () {
      final r = buildProduct(
        input: input(basePrice: 'abc', displayOrder: 'x'),
        def: def,
        original: null,
        takenIds: const {},
        ingredientIds: {ingredientId},
      );
      expect(r.product, isNull);
      expect(r.fieldErrors['basePrice'], AppStrings.invalidMoney);
      expect(
        r.issues,
        containsAll([
          '${AppStrings.basePrice}: ${AppStrings.invalidMoney}',
          AppStrings.issue('displayOrder'),
        ]),
      );
    });

    test('an edited product keeps its id and image', () {
      final original = product('p1', category: def.id);
      final r = buildProduct(
        input: input(),
        def: def,
        original: original,
        takenIds: const {},
        ingredientIds: {ingredientId},
      );
      expect(r.product?.id, 'p1');
      expect(r.product?.imageAssetId, 'final_p1');
    });

    test('the live stop until a time is kept unless the switch was used', () {
      expect(keptUnavailableUntil(cleared: false, live: 9), 9);
      expect(keptUnavailableUntil(cleared: true, live: 9), isNull);
    });

    test('taken ids include product drafts, not ingredient drafts', () {
      expect(
        takenProductIds(
          [product('a')],
          const [
            Draft(target: 'products/b', kind: DraftKind.product, changes: {}),
            Draft(
              target: 'ingredients/c',
              kind: DraftKind.ingredient,
              changes: {},
            ),
          ],
        ),
        {'a', 'b'},
      );
    });

    test('defaults: only allowed, existing, not yet added', () {
      final all = {
        for (final id in def.allowedIngredientIds) id: ingredient(id),
      };
      final addable = addableDefaults(def, all, [
        ProductIngredient(ingredientId: ingredientId, qty: 1, removable: true),
      ]);
      expect(addable, isNot(contains(ingredientId)));
      expect(addable.length, def.allowedIngredientIds.length - 1);
      final copy = copyDefault(
        const ProductIngredient(
          ingredientId: 'x',
          qty: 1,
          removable: true,
          refundOnRemove: true,
          refundAmount: 500,
        ),
        qty: 3,
      );
      expect(copy.qty, 3);
      expect(copy.refundAmount, 500);
    });
  });

  group('ingredient form', () {
    final original = ingredient('cheese', ar: 'جبنة');

    test('a valid edit keeps the id and size multipliers', () {
      final r = buildIngredient(
        original: original,
        nameAr: ' موتزاريلا ',
        nameEn: '',
        extraPrice: '20',
        assetId: null,
        isAvailable: false,
        unavailableUntil: null,
        ingredientAssets: {original.assetId},
      );
      expect(r.issues, isEmpty);
      expect(r.priceError, isNull);
      expect(r.ingredient?.name, 'موتزاريلا');
      expect(r.ingredient?.names, {'ar': 'موتزاريلا'});
      expect(r.ingredient?.extraPrice, 2000);
      expect(r.ingredient?.assetId, original.assetId);
      expect(r.ingredient?.isAvailable, isFalse);
    });

    test('an unreadable price is reported on the field', () {
      final r = buildIngredient(
        original: original,
        nameAr: 'جبنة',
        nameEn: '',
        extraPrice: '?',
        assetId: null,
        isAvailable: true,
        unavailableUntil: null,
        ingredientAssets: {original.assetId},
      );
      expect(r.ingredient, isNull);
      expect(r.priceError, AppStrings.invalidMoney);
    });
  });

  group('offer form', () {
    OfferFormInput input({
      OfferList list = OfferList.auto,
      String code = '',
      String value = '10',
      DateTime? lastDay,
    }) => OfferFormInput(
      list: list,
      nameAr: 'خصم',
      nameEn: '',
      kind: OfferKind.percent,
      value: value,
      categoryId: null,
      minOrder: '',
      maxDiscount: '',
      start: null,
      lastDay: lastDay,
      isActive: true,
      code: code,
      maxUses: '',
    );

    test('a new automatic offer takes a new id; the end is exclusive', () {
      var asked = 0;
      final r = buildOffer(
        input: input(lastDay: DateTime(2026, 12, 31)),
        original: null,
        existing: const [],
        categoryIds: const {},
        newId: () {
          asked++;
          return 'o1';
        },
      );
      expect(r.issues, isEmpty);
      expect(asked, 1);
      expect(r.offer?.id, 'o1');
      expect(r.offer?.endsAtMs, DateTime(2027).millisecondsSinceEpoch);
      expect(lastDayOf(r.offer!.endsAtMs!), DateTime(2026, 12, 31));
    });

    test('a coupon is named by its code and never asks for an id', () {
      final r = buildOffer(
        input: input(list: OfferList.coupons, code: 'eid 26'),
        original: null,
        existing: const [],
        categoryIds: const {},
        newId: () => fail('a coupon id is its code'),
      );
      expect(r.offer?.id, 'EID26');
      expect(OfferList.coupons.saveChange(r.offer!).path, 'coupons/EID26');
    });

    test('values are shown as typed', () {
      const percent = Offer(
        id: 'a',
        name: 'x',
        kind: OfferKind.percent,
        value: 15,
      );
      const amount = Offer(
        id: 'b',
        name: 'x',
        kind: OfferKind.amount,
        value: 5000,
      );
      expect(offerValueText(percent), '15');
      expect(offerValueText(amount), AppStrings.egp(5000));
      expect(OfferList.editRouteOf(percent), '/offers/auto/a');
      expect(offerActiveChange(percent, false).after['isActive'], isFalse);
    });
  });

  group('store settings form', () {
    test('reads the location and delivery pricing', () {
      final s = parseStoreSettings(
        lat: '30.46',
        lng: '31.18',
        perKm: '6',
        minFee: '25',
        maxKm: '15',
        dayEndHour: 4,
      )!;
      expect(s.location.lat, 30.46);
      expect(s.delivery.perKm, 600);
      expect(s.delivery.minFee, 2500);
      expect(s.delivery.maxDistanceMeters, 15000);
      expect(s.dayEndHour, 4);
      final change = storeSettingsChange(s, s);
      expect(change.path, storeSettingsPath);
      expect(change.action, 'saveStoreSettings');
    });

    test('refuses an out of range or unreadable number', () {
      String? bad(String lat, String maxKm) => parseStoreSettings(
        lat: lat,
        lng: '31',
        perKm: '6',
        minFee: '25',
        maxKm: maxKm,
        dayEndHour: 4,
      )?.toString();
      expect(bad('91', '15'), isNull);
      expect(bad('x', '15'), isNull);
      expect(bad('30', '0'), isNull);
    });
  });
}
