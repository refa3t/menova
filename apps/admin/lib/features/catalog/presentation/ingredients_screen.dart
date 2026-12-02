import 'package:core/core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/strings/app_strings.dart';
import '../../../core/widgets/admin_app_bar.dart';
import '../data/catalog_providers.dart';
import '../domain/availability_changes.dart';
import '../domain/catalog_filters.dart';
import 'availability_actions.dart';
import 'catalog_list_widgets.dart';

/// Every ingredient with its image, extra price, the categories that use it
/// and a quick availability switch (P3-03), with filters by category and
/// status, and selecting several to stop or start at once. An unavailable
/// ingredient can no longer be added as an extra.
class IngredientsScreen extends ConsumerStatefulWidget {
  const IngredientsScreen({super.key});

  @override
  ConsumerState<IngredientsScreen> createState() => _IngredientsScreenState();
}

class _IngredientsScreenState extends ConsumerState<IngredientsScreen>
    with CatalogSelectionState<IngredientsScreen, Ingredient> {
  String? _category;
  StatusFilter _status = StatusFilter.all;
  String _query = '';

  @override
  ListedRecords<Ingredient> get records => ingredientRecords;

  /// The selected ingredients, in the order they were selected.
  List<Ingredient> _chosen(Map<String, Ingredient> all) => [
    for (final id in selected) ?all[id],
  ];

  @override
  Widget build(BuildContext context) {
    final ingredients = ref.watch(ingredientsProvider);
    return Scaffold(
      appBar: const AdminAppBar(title: Text(AppStrings.ingredients)),
      body: ingredients.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, _) => const Center(child: Text(AppStrings.loadError)),
        data: _list,
      ),
    );
  }

  Widget _list(Map<String, Ingredient> all) {
    final defs = ref.watch(definitionsProvider);
    final assets = ref.watch(assetsProvider).value ?? const {};
    final drafts = ref.watch(draftTargetsProvider);
    final now = watchNow(all.values);
    final shown = filterIngredients(
      all.values,
      category: _category == null ? null : defs[_category],
      status: _status,
      query: _query,
      draftTargets: drafts,
      now: now,
    );
    String subtitle(Ingredient i) =>
        '${AppStrings.price(i.extraPrice)} · ${AppStrings.usedIn}: '
        '${categoriesUsing(defs.values, i.id).join('، ')}'
        '${drafts.contains(records.pathOf(i)) ? ' · ${AppStrings.hasDraft}' : ''}';

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const Text(AppStrings.ingredientsNote),
        const SizedBox(height: 8),
        CatalogFilterBar(
          definitions: defs.values,
          category: _category,
          onCategory: (c) => setState(() => _category = c),
          onQuery: (q) => setState(() => _query = q),
          searchWidth: 280,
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
        for (final i in shown)
          CatalogRecordTile<Ingredient>(
            records: records,
            record: i,
            now: now,
            asset: assets[i.assetId],
            title: i.names['ar'] ?? i.name,
            subtitle: subtitle(i),
            selected: selected.contains(i.id),
            busy: busy,
            onSelect: (on) => select(i.id, on: on),
            onOpen: () => context.push('/ingredients/${i.id}'),
            onSet: (v) => setAvailable(i, v),
            onStopForDay: () => stopForDay(i),
          ),
      ],
    );
  }
}
