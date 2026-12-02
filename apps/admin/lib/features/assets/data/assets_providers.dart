import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../audit/data/audit_providers.dart';
import '../domain/asset_replacer.dart';
import '../domain/image_uploader.dart';
import 'cloudinary_uploader.dart';

final uploaderProvider = Provider<ImageUploader>((ref) => CloudinaryUploader());

final assetReplacerProvider = Provider<AssetReplacer>(
  (ref) => AssetReplacer(
    uploader: ref.watch(uploaderProvider),
    writer: ref.watch(auditedWriterProvider),
  ),
);
