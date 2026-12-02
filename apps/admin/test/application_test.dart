import 'dart:typed_data';

import 'package:admin/features/assets/domain/asset_replacer.dart';
import 'package:admin/features/assets/domain/asset_versions.dart';
import 'package:admin/features/assets/domain/image_uploader.dart';
import 'package:admin/features/audit/domain/audited_change.dart';
import 'package:admin/features/auth/domain/access_stream.dart';
import 'package:admin/features/auth/domain/admin_access.dart';
import 'package:admin/features/catalog/domain/catalog_check.dart';
import 'package:admin/features/catalog/domain/category_content_changes.dart';
import 'package:admin/features/drafts/domain/draft.dart';
import 'package:admin/features/drafts/domain/draft_publishing.dart';
import 'package:admin/features/reports/domain/chart_scale.dart';
import 'package:category_definitions/category_definitions.dart';
import 'package:core/core.dart';
import 'package:flutter_test/flutter_test.dart';

import 'catalog_filters_test.dart' show ingredient, product;
import 'support/fakes.dart';

AuditedChange change(String path) =>
    AuditedChange(action: 'a', path: path, after: const {});

void main() {
  group('commitInChunks', () {
    test('commits in runs and retries a refused run one by one', () async {
      final commits = <List<String>>[];
      final changes = [for (var i = 0; i < 12; i++) change('d/$i')];
      final progress = <int>[];
      final failed = await commitInChunks(changes, (batch) async {
        commits.add([for (final c in batch) c.path]);
        if (batch.any((c) => c.path == 'd/3')) throw StateError('refused');
      }, onProgress: (done, total) => progress.add(done));
      expect(failed, ['d/3']);
      // A run of ten (refused), its ten retries, then the last two.
      expect(commits.first, hasLength(maxChangesPerBatch));
      expect(commits.length, 1 + maxChangesPerBatch + 1);
      expect(progress, [10, 12]);
    });
  });

  group('access', () {
    test(
      'signed out, or a granting claim, never reads the staff record',
      () async {
        final staff = FakeStaffRoleLookup();
        expect(await watchAdminAccess(null, staff).single, isA<SignedOut>());
        final byClaim = await watchAdminAccess((
          uid: 'u',
          email: 'o@example.com',
          roleClaim: 'owner',
          emailVerified: false,
        ), staff).single;
        expect((byClaim as Granted).role, AdminRole.owner);
        expect(staff.asked, isEmpty);
      },
    );

    test('a staff record is followed live; an unreadable one denies', () async {
      final staff = FakeStaffRoleLookup();
      final seen = <AdminAccess>[];
      final sub = watchAdminAccess((
        uid: 'u',
        email: 'M@Example.com',
        roleClaim: null,
        emailVerified: true,
      ), staff).listen(seen.add);
      await pumpEventQueue();
      staff.setRole('m@example.com', 'menu_manager');
      await pumpEventQueue();
      staff.setRole('m@example.com', null);
      await pumpEventQueue();
      staff.fail('m@example.com');
      await pumpEventQueue();
      await sub.cancel();
      expect(seen, [isA<Granted>(), isA<Denied>(), isA<Denied>()]);
      expect(staff.asked, ['M@Example.com']);
    });
  });

  group('draft publishing', () {
    final def = loadBundledDefinitions().definitions.values.first;
    final live = Product(
      id: 'p1',
      categoryId: def.id,
      name: 'TEMP',
      description: '',
      basePrice: 13000,
      imageAssetId: 'final_p1',
      defaults: const [],
      isAvailable: true,
      sizeDeltas: {for (final s in def.sizes) s.id: 0},
      optionDeltas: {
        for (final g in def.optionGroups)
          for (final c in g.choices) c.id: 0,
      },
      groupId: productGroupRequired(def) ? def.productGroups.first.id : null,
    );
    final catalog = CatalogSnapshot(
      products: [live],
      definitions: {def.id: def},
    );

    test('a valid draft is written audited, dropping the draft', () async {
      final writer = RecordingAuditedWriter();
      const draft = Draft(
        target: 'products/p1',
        kind: DraftKind.product,
        changes: {'basePrice': 14000},
      );
      final result = await DraftPublisher(
        writer,
      ).publish(testManager, [draft], catalog);
      expect(result.published, 1);
      expect(result.failed, isEmpty);
      final saved = writer.saved.single;
      expect(saved.action, 'saveProduct');
      expect(saved.path, 'products/p1');
      expect(saved.before, live.toJson());
      expect(saved.after['basePrice'], 14000);
      expect(writer.deleted, ['drafts/products__p1']);
    });

    test('an invalid or refused draft fails alone', () async {
      final writer = RecordingAuditedWriter(failing: {'ingredients/i1'});
      final result = await DraftPublisher(writer).publish(
        testManager,
        const [
          Draft(
            target: 'products/p1',
            kind: DraftKind.product,
            changes: {'name': ''},
          ),
          Draft(
            target: 'ingredients/i1',
            kind: DraftKind.ingredient,
            changes: {'extraPrice': 2000},
          ),
        ],
        CatalogSnapshot(
          products: [live],
          definitions: {def.id: def},
          ingredients: {'i1': ingredient('i1', ar: 'جبنة')},
          assets: {
            'ing_i1': const Asset(
              id: 'ing_i1',
              kind: ingredientImageKind,
              name: 'x',
              publicId: 'x',
              secureUrl: 'https://example.invalid/x.webp',
              version: 1,
              layerOrder: 1,
              allowedCategoryIds: [],
            ),
          },
        ),
      );
      expect(result.published, 0);
      // Named by the record it would publish (here, an empty name).
      expect(result.failed, ['', 'جبنة']);
      expect(writer.saved, isEmpty);
    });

    test('a stored draft that does not read is skipped', () {
      expect(Draft.tryParse({'target': 'offers/o1', 'changes': {}}), isNull);
      expect(Draft.tryParse({'target': 'products/p1'}), isNull);
      final d = Draft.tryParse({
        'target': 'products/p1',
        'changes': {'basePrice': 1},
        'isNew': true,
      })!;
      expect(d.kind, DraftKind.product);
      expect(d.isNew, isTrue);
      expect(DraftKind.ingredient.auditAction, 'saveIngredient');
    });

    test('an edit page opens the live record with its draft on top', () {
      const draft = Draft(
        target: 'products/p1',
        kind: DraftKind.product,
        changes: {'basePrice': 14000},
      );
      Product? edited(Draft? d) => withDraft(
        live,
        d,
        fromJson: Product.fromJson,
        toJson: (p) => p.toJson(),
      );
      expect(edited(draft)?.basePrice, 14000);
      expect(edited(null), live);
      expect(draftOf([draft], 'products/p1'), draft);
      expect(draftOf([draft], 'products/p2'), isNull);
    });
  });

  group('assets', () {
    final p = product('p1', category: 'pizza');

    test('a product photo starts at version 1 in its category', () {
      final json = productPhotoAsset(p, null, const [
        UploadedFile(publicId: 'id1', secureUrl: 'https://example.invalid/1'),
      ]);
      final a = Asset.fromJson(json);
      expect(a.id, 'final_p1');
      expect(a.kind, productPhotoKind);
      expect(a.version, 1);
      expect(a.allowedCategoryIds, ['pizza']);
      expect(a.adminReplaceable, isTrue);
    });

    test('an ingredient image keeps its structure; the rest are variants', () {
      const current = Asset(
        id: 'ing_cheese',
        kind: ingredientImageKind,
        name: 'cheese',
        publicId: 'old',
        secureUrl: 'https://example.invalid/old',
        version: 2,
        layerOrder: 7,
        allowedCategoryIds: ['pizza'],
      );
      final json = ingredientImageAsset(current, const [
        UploadedFile(publicId: 'n1', secureUrl: 'https://example.invalid/1'),
        UploadedFile(publicId: 'n2', secureUrl: 'https://example.invalid/2'),
      ]);
      expect(json['version'], 3);
      expect(json['layerOrder'], 7);
      expect(json['publicId'], 'n1');
      expect(json['variants'], ['https://example.invalid/2']);
    });

    test('nothing is written when an upload fails', () async {
      final writer = RecordingAuditedWriter();
      final replacer = AssetReplacer(
        uploader: FakeUploader(failing: 'b.png'),
        writer: writer,
      );
      Future<void> replace(List<String> names) => replacer.replace(
        who: testManager,
        path: assetPath('final_p1'),
        files: [for (final n in names) (name: n, bytes: Uint8List(0))],
        after: (files) => {'secureUrl': files.first.secureUrl},
      );
      await expectLater(replace(['a.png', 'b.png']), throwsStateError);
      expect(writer.saved, isEmpty);
      await replace(['a.png']);
      expect(writer.saved.single.action, 'replaceAsset');
      expect(writer.saved.single.path, 'assets/final_p1');
      expect(writer.saved.single.after, {
        'secureUrl': 'https://example.invalid/a.png',
      });
    });
  });

  group('catalog changes', () {
    test('moving swaps two neighbours, audited', () {
      const list = [
        CategoryContent(categoryId: 'a', isVisible: true, displayOrder: 0),
        CategoryContent(categoryId: 'b', isVisible: false, displayOrder: 1),
      ];
      final changes = categorySwapChanges(list, 0, 1);
      expect(
        [for (final c in changes) c.path],
        ['categoryContent/a', 'categoryContent/b'],
      );
      expect(changes[0].after['displayOrder'], 1);
      expect(changes[1].after['displayOrder'], 0);
      expect(changes[1].after['isVisible'], isFalse);
      expect(
        categoryVisibilityChange(list[1], true).after['isVisible'],
        isTrue,
      );
      expect(definedCategories(list, {'b'}).single.categoryId, 'b');
    });

    test('only broken products still on sale are taken off', () {
      final changes = disableBrokenChanges([
        product('on'),
        product('off', available: false),
      ]);
      expect(changes.single.path, 'products/on');
      expect(changes.single.action, 'validateCatalog');
      expect(changes.single.after['isAvailable'], isFalse);
    });
  });

  test('the chart scale reaches the peak in at most five clean steps', () {
    expect(chartScale(0), (10000, 4));
    expect(chartScale(120000), (25000, 5)); // 1200 pounds: 5 × 250
    expect(chartScale(300), (100, 3)); // 3 pounds: 3 × 1
  });

  test('roles manage their areas', () {
    expect(canManage(AdminRole.owner, AdminArea.staff), isTrue);
    expect(canManage(AdminRole.menuManager, AdminArea.staff), isFalse);
    expect(canManage(AdminRole.menuManager, AdminArea.offers), isTrue);
  });
}
