import 'package:core/core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/strings/app_strings.dart';
import '../../../core/widgets/admin_app_bar.dart';
import '../../../core/widgets/form_parts.dart';
import '../../auth/data/auth_providers.dart';
import '../../drafts/data/drafts_providers.dart';
import '../../drafts/domain/draft.dart';
import '../../drafts/presentation/draft_editing.dart';
import '../data/catalog_providers.dart';
import '../domain/ingredient_form.dart';
import '../domain/product_form.dart';
import 'catalog_list_widgets.dart';

/// Edits one ingredient (P3-03): names, extra price (one price wherever it
/// is used), availability and its image, picked from the ingredient images.
/// Checked by `validateIngredient`, then saved as a draft that an admin
/// publishes (P3-09).
class IngredientEditScreen extends ConsumerStatefulWidget {
  const IngredientEditScreen({super.key, required this.ingredientId});

  final String ingredientId;

  @override
  ConsumerState<IngredientEditScreen> createState() =>
      _IngredientEditScreenState();
}

class _IngredientEditScreenState extends ConsumerState<IngredientEditScreen> {
  final _nameAr = TextEditingController();
  final _nameEn = TextEditingController();
  final _price = TextEditingController();

  /// The ingredient being edited: the live one with its draft, if any.
  Ingredient? _original;

  /// The ingredient customers see now.
  Ingredient? _live;
  Draft? _draft;
  String? _assetId;
  bool _available = true;

  /// A stop until a time, shown as loaded; see [keptUnavailableUntil].
  int? _until;
  bool _untilCleared = false;
  bool _saving = false;
  List<String> _issues = const [];
  String? _priceError;

  String get _target => 'ingredients/${widget.ingredientId}';

  @override
  void dispose() {
    _nameAr.dispose();
    _nameEn.dispose();
    _price.dispose();
    super.dispose();
  }

  void _load(Ingredient live, Draft? draft) {
    if (_original != null) return;
    _live = live;
    _draft = draft;
    final i = withDraft(
      live,
      draft,
      fromJson: Ingredient.fromJson,
      toJson: (i) => i.toJson(),
    )!;
    _original = i;
    _nameAr.text = i.names['ar'] ?? i.name;
    _nameEn.text = i.names['en'] ?? '';
    _price.text = AppStrings.egp(i.extraPrice);
    _assetId = i.assetId;
    _available = i.isAvailable;
    _until = i.unavailableUntil;
    _untilCleared = draft?.changes.containsKey('unavailableUntil') ?? false;
  }

  Future<void> _save(Set<String> ingredientAssets) async {
    final who = ref.read(grantedAdminProvider);
    final original = _original;
    if (who == null || original == null || _saving) return;
    final result = buildIngredient(
      original: original,
      nameAr: _nameAr.text,
      nameEn: _nameEn.text,
      extraPrice: _price.text,
      assetId: _assetId,
      isAvailable: _available,
      unavailableUntil: keptUnavailableUntil(
        cleared: _untilCleared,
        live: _live?.unavailableUntil,
      ),
      ingredientAssets: ingredientAssets,
    );
    setState(() {
      _issues = result.issues;
      _priceError = result.priceError;
    });
    final after = result.ingredient;
    if (after == null) return;
    setState(() => _saving = true);
    await saveDraftAndClose(
      context,
      ref,
      who: who,
      kind: DraftKind.ingredient,
      target: _target,
      live: _live?.toJson(),
      edited: after.toJson(),
    );
    if (mounted) setState(() => _saving = false);
  }

  @override
  Widget build(BuildContext context) {
    final ingredient = ref
        .watch(ingredientsProvider)
        .value?[widget.ingredientId];
    final assets = ref.watch(assetsProvider).value;
    final drafts = ref.watch(draftsProvider).value;
    if (ingredient == null || assets == null || drafts == null) {
      return const LoadingPage();
    }
    _load(ingredient, draftOf(drafts, _target));
    final pickable = {
      for (final id in ingredientAssetIds(assets)) id: assets[id]!,
    };
    const gap = SizedBox(height: 12);
    return Scaffold(
      appBar: const AdminAppBar(title: Text(AppStrings.editIngredient)),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              if (_draft case final d?) PendingDraftNote(draft: d),
              NameFields(arabic: _nameAr, english: _nameEn),
              gap,
              MoneyField(
                controller: _price,
                label: AppStrings.extraPrice,
                hint: AppStrings.extraPriceHint,
                error: _priceError,
                errorMaxLines: 2,
              ),
              gap,
              AvailabilitySwitchTile(
                isAvailable: _available,
                until: _until,
                onChanged: (v) => setState(() {
                  _available = v;
                  _until = null;
                  _untilCleared = true;
                }),
              ),
              gap,
              Text(
                AppStrings.image,
                style: Theme.of(context).textTheme.titleSmall,
              ),
              const SizedBox(height: 8),
              AssetPicker(
                assets: pickable,
                selected: _assetId,
                onSelected: (id) => setState(() => _assetId = id),
              ),
              if (_issues.isNotEmpty) ...[gap, IssueList(_issues)],
              const SizedBox(height: 80),
            ],
          ),
        ),
      ),
      bottomNavigationBar: SaveBar(
        saving: _saving,
        label: AppStrings.saveDraft,
        onSave: () => _save(pickable.keys.toSet()),
      ),
    );
  }
}

/// Picks one of [assets] by its image; the selected one is outlined.
class AssetPicker extends StatelessWidget {
  const AssetPicker({
    super.key,
    required this.assets,
    required this.selected,
    required this.onSelected,
  });

  final Map<String, Asset> assets;
  final String? selected;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final e in assets.entries)
          InkWell(
            onTap: () => onSelected(e.key),
            borderRadius: BorderRadius.circular(12),
            child: Container(
              width: 72,
              height: 72,
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  width: e.key == selected ? 3 : 1,
                  color: e.key == selected
                      ? theme.colorScheme.primary
                      : theme.dividerColor,
                ),
              ),
              child: Tooltip(
                message: e.value.name,
                child: Image.network(
                  e.value.secureUrl,
                  errorBuilder: (_, _, _) =>
                      const Icon(Icons.broken_image_outlined),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
