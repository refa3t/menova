import 'dart:typed_data';

/// Where an uploaded file lives: what the image host returned is the source
/// of truth (CLAUDE.md 3.1), never a guessed URL.
class UploadedFile {
  const UploadedFile({required this.publicId, required this.secureUrl});
  final String publicId;
  final String secureUrl;
}

/// Uploads image files. Every upload is a new file: the old one stays for
/// rollback.
abstract interface class ImageUploader {
  Future<UploadedFile> upload(Uint8List bytes, String filename);
}
