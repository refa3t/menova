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
import '../domain/product_form.dart';
import 'catalog_list_widgets.dart';
import 'product_form_sections.dart';

/// Edits (or creates) one product within its category's definition (P3-02):
/// names, description, prices, sizes and options the definition offers,
/// group, availability, display order and default ingredients. Checked
/// with the same validator as the catalog, then saved as a draft that an
/// admin publishes (P3-09); a pending draft opens here on top of the live
/// product.
class ProductEditScreen extends ConsumerStatefulWidget {
  const ProductEditScreen({super.key, this.productId, this.categoryId});

  /// Null for a new product.
  final String? productId;

  /// Category of a new product.
  final String? categoryId;

  @override
  ConsumerState<ProductEditScreen> createState() => _ProductEditScreenState();
}

class _ProductEditScreenState extends ConsumerState<ProductEditScreen> {
  final _nameAr = TextEditingController();
  final _nameEn = TextEditingController();
  final _description = TextEditingController();
  final _basePrice = TextEditingController();
  final _displayOrder = TextEditingController(text: '0');
  final _sizeDeltas = <String, TextEditingController>{};
  final _optionDeltas = <String, TextEditingController>{};
  final _defaults = <ProductIngredient>[];
  String? _categoryId;
  String? _groupId;
  bool _available = true;

  /// A stop until a time, shown as loaded; see [keptUnavailableUntil].
  int? _until;
  bool _untilCleared = false;

  /// The product being edited: the live one with its draft, if any.
  Product? _original;

  /// The product customers see now (null for a new one).
  Product? _live;
  Draft? _draft;
  bool _loaded = false;
  bool _saving = false;
  List<String> _issues = const [];

  /// Error shown on a field, by validator path (`basePrice`, `groupId`...).
  Map<String, String> _fieldErrors = const {};

  @override
  void dispose() {
    for (final c in [
      _nameAr,
      _nameEn,
      _description,
      _basePrice,
      _displayOrder,
      ..._sizeDeltas.values,
      ..._optionDeltas.values,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  void _load(
    List<Product> products,
    Map<String, CategoryDefinition> defs,
    List<Draft> drafts,
  ) {
    if (_loaded) return;
    final id = widget.productId;
    _live = products.where((p) => p.id == id).firstOrNull;
    _draft = id == null ? null : draftOf(drafts, 'products/$id');
    final p = withDraft(
      _live,
      _draft,
      fromJson: Product.fromJson,
      toJson: (p) => p.toJson(),
    );
    _original = p;
    // A new product keeps the category just picked in the form.
    _categoryId =
        p?.categoryId ??
        _categoryId ??
        widget.categoryId ??
        defs.keys.firstOrNull;
    _nameAr.text = p?.names['ar'] ?? p?.name ?? '';
    _nameEn.text = p?.names['en'] ?? '';
    _description.text = p?.description ?? '';
    _basePrice.text = p == null ? '' : AppStrings.egp(p.basePrice);
    _displayOrder.text = '${p?.displayOrder ?? products.length}';
    _groupId = p?.groupId;
    _available = p?.isAvailable ?? true;
    _until = p?.unavailableUntil;
    _untilCleared = _draft?.changes.containsKey('unavailableUntil') ?? false;
    _defaults
      ..clear()
      ..addAll(p?.defaults ?? const []);
    _loadPriceFields(defs[_categoryId], p);
    _loaded = true;
  }

  /// One field per size and option choice [def] offers.
  void _loadPriceFields(CategoryDefinition? def, Product? p) {
    for (final s in def?.sizes ?? const <SizeOption>[]) {
      _sizeDeltas[s.id] = TextEditingController(
        text: AppStrings.egp(p?.sizeDeltas[s.id] ?? 0),
      );
    }
    for (final g in def?.optionGroups ?? const <OptionGroup>[]) {
      for (final c in g.choices) {
        _optionDeltas[c.id] = TextEditingController(
          text: AppStrings.egp(p?.optionDeltas[c.id] ?? 0),
        );
      }
    }
  }

  /// A new product starts over in the other category.
  void _changeCategory(
    String? id,
    List<Product> products,
    Map<String, CategoryDefinition> defs,
    List<Draft> drafts,
  ) => setState(() {
    _categoryId = id;
    _groupId = null;
    _defaults.clear();
    _sizeDeltas.clear();
    _optionDeltas.clear();
    _loaded = false;
    _load(products, defs, drafts);
  });

  ProductFormInput get _input => ProductFormInput(
    nameAr: _nameAr.text,
    nameEn: _nameEn.text,
    description: _description.text,
    basePrice: _basePrice.text,
    displayOrder: _displayOrder.text,
    sizeDeltas: {for (final e in _sizeDeltas.entries) e.key: e.value.text},
    optionDeltas: {for (final e in _optionDeltas.entries) e.key: e.value.text},
    defaults: _defaults,
    groupId: _groupId,
    isAvailable: _available,
    unavailableUntil: keptUnavailableUntil(
      cleared: _untilCleared,
      live: _live?.unavailableUntil,
    ),
  );

  Future<void> _save(
    CategoryDefinition def,
    List<Product> products,
    Map<String, Ingredient> ingredients,
    List<Draft> drafts,
  ) async {
    final who = ref.read(grantedAdminProvider);
    if (who == null || _saving) return;
    final result = buildProduct(
      input: _input,
      def: def,
      original: _original,
      takenIds: takenProductIds(products, drafts),
      ingredientIds: ingredients.keys.toSet(),
    );
    setState(() {
      _issues = result.issues;
      _fieldErrors = result.fieldErrors;
    });
    final product = result.product;
    if (product == null) return;
    setState(() => _saving = true);
    await saveDraftAndClose(
      context,
      ref,
      who: who,
      kind: DraftKind.product,
      target: 'products/${product.id}',
      live: _live?.toJson(),
      edited: product.toJson(),
    );
    if (mounted) setState(() => _saving = false);
  }

  @override
  Widget build(BuildContext context) {
    final defs = ref.watch(definitionsProvider);
    final products = ref.watch(productsProvider).value;
    final ingredients = ref.watch(ingredientsProvider).value;
    final drafts = ref.watch(draftsProvider).value;
    if (products == null || ingredients == null || drafts == null) {
      return const LoadingPage();
    }
    _load(products, defs, drafts);
    final def = defs[_categoryId];
    if (def == null) return const MessagePage(AppStrings.loadError);
    const gap = SizedBox(height: 12);

    return Scaffold(
      appBar: AdminAppBar(
        title: Text(
          _original == null ? AppStrings.newProduct : AppStrings.editProduct,
        ),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              if (_draft case final d?) PendingDraftNote(draft: d),
              ProductCategoryField(
                definitions: defs,
                current: def,
                isNew: _original == null,
                onChanged: (id) => _changeCategory(id, products, defs, drafts),
              ),
              gap,
              NameFields(arabic: _nameAr, english: _nameEn),
              gap,
              TextField(
                controller: _description,
                maxLines: 3,
                maxLength: 500,
                decoration: const InputDecoration(
                  labelText: AppStrings.description,
                ),
              ),
              MoneyField(
                controller: _basePrice,
                label: AppStrings.basePrice,
                hint: AppStrings.basePriceHint,
                error: _fieldErrors['basePrice'],
              ),
              ProductPriceFields(
                def: def,
                sizeDeltas: _sizeDeltas,
                optionDeltas: _optionDeltas,
                fieldErrors: _fieldErrors,
              ),
              if (def.productGroups.isNotEmpty) ...[
                gap,
                ProductGroupField(
                  def: def,
                  value: _groupId,
                  error: _fieldErrors['groupId'],
                  onChanged: (v) => setState(() => _groupId = v),
                ),
              ],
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
              SizedBox(
                width: 160,
                child: TextField(
                  controller: _displayOrder,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: AppStrings.displayOrder,
                  ),
                ),
              ),
              gap,
              DefaultIngredientsEditor(
                defaults: _defaults,
                addable: addableDefaults(def, ingredients, _defaults),
                nameOf: (id) =>
                    ingredients[id]?.names['ar'] ?? ingredients[id]?.name ?? id,
                onChanged: (list) => setState(
                  () => _defaults
                    ..clear()
                    ..addAll(list),
                ),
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
        onSave: () => _save(def, products, ingredients, drafts),
      ),
    );
  }
}
