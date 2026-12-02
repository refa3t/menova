import 'dart:typed_data';

import 'package:core/core.dart';

import '../../audit/domain/audited_writer.dart';
import '../../auth/domain/admin_access.dart';
import 'image_uploader.dart';

/// A file to upload: its name and bytes.
typedef ImageFile = ({String name, Uint8List bytes});

/// Replaces an asset (P3-04): uploads the files as new ones, then switches
/// the asset record to the new version in one audited write. When an upload
/// fails nothing is written, so the record keeps its old files.
class AssetReplacer {
  const AssetReplacer({required this.uploader, required this.writer});

  final ImageUploader uploader;
  final AuditedWriter writer;

  Future<void> replace({
    required Granted who,
    required String path,
    required List<ImageFile> files,
    required Json Function(List<UploadedFile> uploaded) after,
    Json? before,
  }) async {
    final uploaded = [
      for (final f in files) await uploader.upload(f.bytes, f.name),
    ];
    await writer.write(
      who: who,
      action: 'replaceAsset',
      path: path,
      before: before,
      after: after(uploaded),
    );
  }
}
