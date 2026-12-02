import 'package:category_definitions/category_definitions.dart';
import 'package:core/core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/strings/app_strings.dart';
import '../../../core/widgets/admin_app_bar.dart';
import '../../../core/widgets/form_parts.dart';
import '../../auth/data/auth_providers.dart';
import '../../catalog/data/catalog_providers.dart';
import '../data/assets_providers.dart';
import '../data/image_picker.dart';
import '../domain/asset_versions.dart';
import '../domain/image_uploader.dart';
import '../domain/inspect_image.dart';

/// Product photos and ingredient images (P3-04): pick, check against the
/// kind's AssetSpec, preview, then upload as new files and switch the asset
/// to the new version in one audited write. A refused file changes nothing;
/// old files stay on Cloudinary. Bases and animation images are not here.
class AssetsScreen extends ConsumerStatefulWidget {
  const AssetsScreen({super.key});

  @override
  ConsumerState<AssetsScreen> createState() => _AssetsScreenState();
}

class _AssetsScreenState extends ConsumerState<AssetsScreen> {
  bool _busy = false;

  Future<void> _replace({
    required String kind,
    required bool multiple,
    required Json Function(List<UploadedFile> files) after,
    required String path,
    Json? before,
  }) async {
    final who = ref.read(grantedAdminProvider);
    final spec = assetSpecOf(ref.read(definitionsProvider).values, kind);
    if (who == null || spec == null || _busy) return;
    final picked = await pickImages(multiple: multiple);
    if (picked.isEmpty || !mounted) return;
    final files = picked.take(maxFilesPerReplacement).toList();
    final checks = [for (final f in files) await inspectImage(f.bytes)];
    final issues = <String>{
      for (final c in checks)
        for (final i in validateAssetFile(c, spec))
          AppStrings.fileIssue(i.path, spec),
    };
    if (!mounted) return;
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => _ReplacePreview(files: files, issues: issues),
    );
    if (ok != true || !mounted) return;
    setState(() => _busy = true);
    await runWithFeedback(
      ScaffoldMessenger.of(context),
      () => ref
          .read(assetReplacerProvider)
          .replace(
            who: who,
            path: path,
            files: [for (final f in files) (name: f.name, bytes: f.bytes)],
            before: before,
            after: after,
          ),
      done: AppStrings.replaced,
      failed: AppStrings.uploadFailed,
    );
    if (mounted) setState(() => _busy = false);
  }

  /// A product's photo: replace its `final` asset, or create the first one.
  Future<void> _productPhoto(Product p, Asset? current) => _replace(
    kind: productPhotoKind,
    multiple: false,
    path: assetPath(p.imageAssetId),
    before: current?.toJson(),
    after: (files) => productPhotoAsset(p, current, files),
  );

  /// An ingredient image: the first file is the main image, the rest are
  /// piece variants.
  Future<void> _ingredientImage(Asset current) => _replace(
    kind: ingredientImageKind,
    multiple: true,
    path: assetPath(current.id),
    before: current.toJson(),
    after: (files) => ingredientImageAsset(current, files),
  );

  @override
  Widget build(BuildContext context) {
    final products = ref.watch(productsProvider).value;
    final assets = ref.watch(assetsProvider).value;
    final ingredients = ref.watch(ingredientsProvider).value ?? const {};
    final loading = products == null || assets == null;
    final busy = _busy
        ? const LinearProgressIndicator()
        : const SizedBox(height: 4);

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: const AdminAppBar(
          title: Text(AppStrings.images),
          bottom: TabBar(
            tabs: [
              Tab(text: AppStrings.productPhotos),
              Tab(text: AppStrings.ingredientImages),
            ],
          ),
        ),
        body: loading
            ? const Center(child: CircularProgressIndicator())
            : TabBarView(
                children: [
                  ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      busy,
                      const Text(AppStrings.imagesNote),
                      const SizedBox(height: 8),
                      for (final p in products)
                        _ProductPhotoTile(
                          product: p,
                          photo: assets[p.imageAssetId],
                          onReplace: _busy
                              ? null
                              : () => _productPhoto(p, assets[p.imageAssetId]),
                        ),
                    ],
                  ),
                  ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      busy,
                      const Text(AppStrings.imagesNote),
                      const Text(AppStrings.variantsNote),
                      const SizedBox(height: 8),
                      for (final a in assets.values.where(
                        (a) => a.kind == ingredientImageKind,
                      ))
                        _IngredientImageTile(
                          asset: a,
                          title: _ingredientTitle(a, ingredients),
                          onReplace: _busy ? null : () => _ingredientImage(a),
                        ),
                    ],
                  ),
                ],
              ),
      ),
    );
  }

  /// The Arabic name of the ingredient using [a], else the asset's name.
  static String _ingredientTitle(Asset a, Map<String, Ingredient> all) =>
      [
        for (final i in all.values)
          if (i.assetId == a.id) i.names['ar'] ?? i.name,
      ].firstOrNull ??
      a.name;
}

/// The picked files over a backdrop that shows transparency, and what is
/// wrong with them; replacing is possible only without issues.
class _ReplacePreview extends StatelessWidget {
  const _ReplacePreview({required this.files, required this.issues});

  final List<PickedImage> files;
  final Set<String> issues;

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text(AppStrings.replaceTitle),
    content: SizedBox(
      width: 420,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final f in files)
                Container(
                  width: 96,
                  height: 96,
                  padding: const EdgeInsets.all(4),
                  // A checkerboard-like backdrop shows transparency.
                  color: const Color(0xFFE6E0D8),
                  child: Image.memory(f.bytes, fit: BoxFit.contain),
                ),
            ],
          ),
          const SizedBox(height: 12),
          for (final i in issues)
            Text(
              '• $i',
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
        ],
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context, false),
        child: const Text(AppStrings.cancel),
      ),
      FilledButton(
        onPressed: issues.isEmpty ? () => Navigator.pop(context, true) : null,
        child: const Text(AppStrings.confirmReplace),
      ),
    ],
  );
}

/// An image from its original URL, or a placeholder.
class _Thumb extends StatelessWidget {
  const _Thumb(this.url, {this.size = 56});

  final String? url;
  final double size;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: size,
    child: url == null
        ? const Icon(Icons.image_not_supported_outlined)
        : Image.network(
            url!,
            errorBuilder: (_, _, _) => const Icon(Icons.broken_image_outlined),
          ),
  );
}

class _ProductPhotoTile extends StatelessWidget {
  const _ProductPhotoTile({
    required this.product,
    required this.photo,
    required this.onReplace,
  });

  final Product product;
  final Asset? photo;

  /// Null while an upload runs.
  final VoidCallback? onReplace;

  @override
  Widget build(BuildContext context) => Card(
    child: ListTile(
      minTileHeight: 72,
      leading: _Thumb(photo?.secureUrl),
      title: Text(product.name),
      subtitle: photo == null ? const Text(AppStrings.noPhoto) : null,
      trailing: OutlinedButton(
        onPressed: onReplace,
        child: Text(
          photo == null ? AppStrings.uploadPhoto : AppStrings.replace,
        ),
      ),
    ),
  );
}

class _IngredientImageTile extends StatelessWidget {
  const _IngredientImageTile({
    required this.asset,
    required this.title,
    required this.onReplace,
  });

  final Asset asset;
  final String title;

  /// Null while an upload runs.
  final VoidCallback? onReplace;

  @override
  Widget build(BuildContext context) => Card(
    child: ListTile(
      minTileHeight: 72,
      leading: _Thumb(asset.secureUrl),
      title: Text(title),
      subtitle: Wrap(
        spacing: 4,
        children: [for (final v in asset.variants) _Thumb(v, size: 28)],
      ),
      trailing: OutlinedButton(
        onPressed: onReplace,
        child: const Text(AppStrings.replace),
      ),
    ),
  );
}
