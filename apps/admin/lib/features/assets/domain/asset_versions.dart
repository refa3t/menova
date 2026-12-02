import 'package:core/core.dart';

import 'image_uploader.dart';

/// Asset kinds the admin may replace (P3-04). Bases and animation images
/// stay with the developer.
const productPhotoKind = 'final';
const ingredientImageKind = 'ingredient';

/// At most this many files per replacement (a main image and its variants).
const maxFilesPerReplacement = 5;

/// The document path of the asset [id].
String assetPath(String id) => 'assets/$id';

/// The spec of [kind] from [definitions] (all categories share it).
AssetSpec? assetSpecOf(Iterable<CategoryDefinition> definitions, String kind) {
  for (final d in definitions) {
    if (d.assetSpecs[kind] case final s?) return s;
  }
  return null;
}

/// The next version of [product]'s photo after uploading [files]: its
/// `final` asset, or the first one ([current] null).
Json productPhotoAsset(
  Product product,
  Asset? current,
  List<UploadedFile> files,
) => Asset(
  id: product.imageAssetId,
  kind: productPhotoKind,
  name: product.name,
  publicId: files.first.publicId,
  secureUrl: files.first.secureUrl,
  version: (current?.version ?? 0) + 1,
  layerOrder: current?.layerOrder ?? 0,
  allowedCategoryIds: current?.allowedCategoryIds ?? [product.categoryId],
  adminReplaceable: true,
).toJson();

/// The next version of an ingredient image after uploading [files]: the
/// first file is the main image, the rest are piece variants. Structure
/// (layer order, categories) stays as it was.
Json ingredientImageAsset(Asset current, List<UploadedFile> files) => {
  ...current.toJson(),
  'publicId': files.first.publicId,
  'secureUrl': files.first.secureUrl,
  'version': current.version + 1,
  'variants': [for (final f in files.skip(1)) f.secureUrl],
};
