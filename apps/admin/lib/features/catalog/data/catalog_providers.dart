import 'dart:async';

import 'package:category_definitions/category_definitions.dart';
import 'package:core/core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/data/firebase_providers.dart';
import '../../../core/domain/clock.dart';
import '../../drafts/data/drafts_providers.dart';
import '../../drafts/domain/draft.dart';
import '../domain/availability_changes.dart';
import '../domain/catalog_filters.dart';
import '../domain/catalog_reader.dart';
import 'firestore_catalog.dart';

/// The developer's category definitions (bundled, read-only for the admin).
final definitionsProvider = Provider<Map<String, CategoryDefinition>>(
  (ref) => loadBundledDefinitions().definitions,
);

final catalogReaderProvider = Provider<CatalogReader>(
  (ref) => FirestoreCatalogReader(ref.watch(firestoreProvider)),
);

final storeSettingsReaderProvider = Provider<StoreSettingsReader>(
  (ref) => FirestoreStoreSettingsReader(ref.watch(firestoreProvider)),
);

/// Every product, live, in list order (the admin also sees unavailable
/// ones).
final productsProvider = StreamProvider<List<Product>>(
  (ref) => ref
      .watch(catalogReaderProvider)
      .watchProducts()
      .map((all) => [...all]..sort(compareProductsForList)),
);

/// Every ingredient record by id, live.
final ingredientsProvider = StreamProvider<Map<String, Ingredient>>(
  (ref) => ref.watch(catalogReaderProvider).watchIngredients(),
);

/// Every asset record by id, live (images to pick from).
final assetsProvider = StreamProvider<Map<String, Asset>>(
  (ref) => ref.watch(catalogReaderProvider).watchAssets(),
);

/// Admin-owned category visibility and order, live, in display order.
final categoryContentProvider = StreamProvider<List<CategoryContent>>(
  (ref) => ref
      .watch(catalogReaderProvider)
      .watchCategoryContent()
      .map(
        (all) =>
            [...all]..sort((a, b) => a.displayOrder.compareTo(b.displayOrder)),
      ),
);

/// The store location and delivery pricing, live.
final storeSettingsProvider = StreamProvider<StoreSettings?>(
  (ref) => ref.watch(storeSettingsReaderProvider).watch(),
);

/// Targets (`products/{id}`, `ingredients/{id}`) with a pending draft, live.
final draftTargetsProvider = Provider<Set<String>>(
  (ref) => {
    for (final d in ref.watch(draftsProvider).value ?? const <Draft>[])
      d.target,
  },
);

/// The time the lists decide availability for, given [next] (epoch
/// milliseconds): the earliest «stopped until» still ahead among what they
/// show, or null. One timer refreshes it then, so a row stopped until a
/// time turns available by itself; no polling.
final availabilityNowProvider = Provider.autoDispose.family<DateTime, int?>((
  ref,
  next,
) {
  final now = ref.watch(clockProvider)();
  if (next != null) {
    final timer = Timer(refreshDelay(now, next), ref.invalidateSelf);
    ref.onDispose(timer.cancel);
  }
  return now;
});
