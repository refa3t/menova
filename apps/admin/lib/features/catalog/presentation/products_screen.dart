import 'package:core/core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/strings/app_strings.dart';
import '../../../core/widgets/admin_app_bar.dart';
import '../data/catalog_providers.dart';
import '../domain/availability_changes.dart';
import '../domain/catalog_check.dart';
import '../domain/catalog_filters.dart';
import 'availability_actions.dart';
import 'catalog_list_widgets.dart';

/// Products by category (P3-02): image, compact prices, filters by category
/// and status, search, open to edit, a quick availability switch, and
/// selecting several to stop or start them at once (each switch and each
/// selected product is an audited save).
class ProductsScreen extends ConsumerStatefulWidget {
  const ProductsScreen({super.key});

  @override
  ConsumerState<ProductsScreen> createState() => _ProductsScreenState();
}

class _ProductsScreenState extends ConsumerState<ProductsScreen>
    with CatalogSelectionState<ProductsScreen, Product> {
  String? _category;
  StatusFilter _status = StatusFilter.all;
  String _query = '';

  @override
  ListedRecords<Product> get records => productRecords;

  /// The selected products, in list order.
  List<Product> _chosen(List<Product> all) => [
    for (final p in all)
      if (selected.contains(p.id)) p,
  ];

  @override
  Widget build(BuildContext context) {
    final products = ref.watch(productsProvider);
    return Scaffold(
      appBar: const AdminAppBar(title: Text(AppStrings.products)),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push(
          '/products/new${_category == null ? '' : '?category=$_category'}',
        ),
        icon: const Icon(Icons.add),
        label: const Text(AppStrings.newProduct),
      ),
      body: products.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, _) => const Center(child: Text(AppStrings.loadError)),
        data: _list,
      ),
    );
  }

  Widget _list(List<Product> all) {
    final defs = ref.watch(definitionsProvider);
    final assets = ref.watch(assetsProvider).value ?? const {};
    final drafts = ref.watch(draftTargetsProvider);
    final ingredients = ref.watch(ingredientsProvider).value ?? const {};
    final now = watchNow(all);
    final shown = filterProducts(
      all,
      categoryId: _category,
      status: _status,
      query: _query,
      draftTargets: drafts,
      now: now,
    );
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
      children: [
        CatalogFilterBar(
          definitions: defs.values,
          category: _category,
          onCategory: (c) => setState(() => _category = c),
          onQuery: (q) => setState(() => _query = q),
        ),
        const SizedBox(height: 8),
        StatusFilterChips(
          value: _status,
          onChanged: (s) => setState(() => _status = s),
        ),
        const SizedBox(height: 12),
        if (selected.isNotEmpty || busy)
          BulkAvailabilityBar(
            selected: selected.length,
            progress: progress,
            onSelectAllShown: shown.isEmpty ? null : () => selectAll(shown),
            onClear: clearSelection,
            onSet: (v) => setSelected(_chosen(all), v),
            onStopForDay: () => setSelected(_chosen(all), false, forDay: true),
          ),
        if (shown.isEmpty) const NoMatches(),
        for (final p in shown)
          CatalogRecordTile<Product>(
            records: records,
            record: p,
            now: now,
            asset: assets[p.imageAssetId],
            title: p.name,
            subtitle: _subtitle(
              p,
              defs[p.categoryId],
              drafts,
              ingredients,
              now,
            ),
            selected: selected.contains(p.id),
            busy: busy,
            onSelect: (on) => select(p.id, on: on),
            onOpen: () => context.push('/products/${p.id}'),
            onSet: (v) => setAvailable(p, v),
            onStopForDay: () => stopForDay(p),
          ),
      ],
    );
  }

  /// Its category, prices by size, whether it has a pending draft, and why
  /// guests cannot order it while a non-removable default is stopped.
  String _subtitle(
    Product p,
    CategoryDefinition? def,
    Set<String> drafts,
    Map<String, Ingredient> ingredients,
    DateTime now,
  ) {
    final stopped = stoppedEssentialIngredients(p, ingredients, now);
    return '${def?.names['ar'] ?? p.categoryId}'
        ' · ${AppStrings.prices(sizePrices(p, def))}'
        '${drafts.contains(records.pathOf(p)) ? ' · ${AppStrings.hasDraft}' : ''}'
        '${stopped.isEmpty ? '' : ' · ${AppStrings.essentialStopped(ingredientNames(stopped, ingredients))}'}';
  }
}
