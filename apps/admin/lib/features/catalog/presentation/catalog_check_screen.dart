import 'package:category_definitions/category_definitions.dart';
import 'package:core/core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/strings/app_strings.dart';
import '../../../core/widgets/admin_app_bar.dart';
import '../../../core/widgets/form_parts.dart';
import '../../assets/domain/asset_versions.dart';
import '../../audit/data/audit_providers.dart';
import '../../audit/domain/audited_writer.dart';
import '../../auth/data/auth_providers.dart';
import '../data/catalog_providers.dart';
import '../domain/catalog_check.dart';

/// Checks the live catalog against the definitions (P3-06) and lets the
/// admin take broken products off sale (audited). Runs on demand: Spark has
/// no scheduled server jobs; the storefront also hides any category whose
/// definition is invalid (fail-closed).
class CatalogCheckScreen extends ConsumerStatefulWidget {
  const CatalogCheckScreen({super.key});

  @override
  ConsumerState<CatalogCheckScreen> createState() => _CatalogCheckScreenState();
}

class _CatalogCheckScreenState extends ConsumerState<CatalogCheckScreen> {
  bool _busy = false;

  /// Takes the broken products off sale, one audited save each; stops at
  /// the first failure.
  Future<void> _disable(List<Product> broken) async {
    final who = ref.read(grantedAdminProvider);
    if (who == null || _busy) return;
    setState(() => _busy = true);
    final writer = ref.read(auditedWriterProvider);
    await runWithFeedback(ScaffoldMessenger.of(context), () async {
      for (final c in disableBrokenChanges(broken)) {
        await writer.apply(who, c);
      }
    }, done: AppStrings.disabledDone);
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final defs = ref.watch(definitionsProvider);
    final products = ref.watch(productsProvider).value;
    final ingredients = ref.watch(ingredientsProvider).value;
    final assets = ref.watch(assetsProvider).value;
    if (products == null || ingredients == null || assets == null) {
      return const LoadingPage();
    }
    final findings = checkCatalog(
      definitions: defs,
      products: products,
      ingredients: ingredients,
      ingredientAssets: {
        for (final a in assets.values)
          if (a.kind == ingredientImageKind) a.id,
      },
    );
    final byId = {for (final p in products) p.id: p};
    final broken = brokenProducts(findings, byId);
    final stops = essentialStops(products, ingredients, DateTime.now());

    return Scaffold(
      appBar: const AdminAppBar(title: Text(AppStrings.catalogCheck)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text(AppStrings.catalogNote),
          const SizedBox(height: 16),
          if (findings.isEmpty)
            const Card(
              child: ListTile(
                leading: Icon(Icons.check_circle_outline),
                title: Text(AppStrings.catalogOk),
              ),
            )
          else ...[
            Text(
              AppStrings.findings(findings.length),
              style: TextStyle(
                color: Theme.of(context).colorScheme.error,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            for (final f in findings)
              _FindingCard(
                finding: f,
                product: byId[f.id],
                ingredient: ingredients[f.id],
                def: defs[byId[f.id]?.categoryId],
              ),
            const SizedBox(height: 12),
            if (broken.any((p) => p.isAvailable))
              FilledButton.icon(
                onPressed: _busy ? null : () => _disable(broken),
                icon: const Icon(Icons.block),
                label: const Text(AppStrings.disableBroken),
              ),
          ],
          if (stops.isNotEmpty) ...[
            const SizedBox(height: 24),
            Text(
              AppStrings.essentialStoppedTitle,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 4),
            const Text(AppStrings.essentialStoppedNote),
            const SizedBox(height: 8),
            for (final s in stops)
              Card(
                child: ListTile(
                  leading: const Icon(Icons.pause_circle_outline),
                  title: Text(
                    '${AppStrings.productLabel}: '
                    '${s.product.names['ar'] ?? s.product.name}',
                  ),
                  subtitle: Text(
                    AppStrings.essentialStopped(
                      ingredientNames(s.ingredientIds, ingredients),
                    ),
                  ),
                  trailing: const Icon(Icons.chevron_left),
                  onTap: () => context.push('/products/${s.product.id}'),
                ),
              ),
          ],
        ],
      ),
    );
  }
}

/// One finding: the record, its issues, and opening it to fix them.
class _FindingCard extends StatelessWidget {
  const _FindingCard({
    required this.finding,
    required this.product,
    required this.ingredient,
    required this.def,
  });

  final CatalogFinding finding;
  final Product? product;
  final Ingredient? ingredient;
  final CategoryDefinition? def;

  bool get _isProduct => finding.kind == productFinding;

  String get _title => _isProduct
      ? '${AppStrings.productLabel}: ${product?.name ?? finding.id}'
      : '${AppStrings.ingredientLabel}: '
            '${ingredient?.names['ar'] ?? ingredient?.name ?? finding.id}';

  String get _issues => {
    for (final i in finding.issues)
      _isProduct
          ? AppStrings.productIssue(i.path, product, def)
          : AppStrings.issue(i.path),
  }.join('\n');

  @override
  Widget build(BuildContext context) => Card(
    child: ListTile(
      title: Text(_title),
      subtitle: Text(_issues),
      trailing: const Icon(Icons.chevron_left),
      onTap: () => context.push(
        _isProduct ? '/products/${finding.id}' : '/ingredients/${finding.id}',
      ),
    ),
  );
}
