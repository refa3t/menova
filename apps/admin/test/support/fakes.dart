import 'dart:async';
import 'dart:typed_data';

import 'package:admin/features/assets/domain/image_uploader.dart';
import 'package:admin/features/audit/domain/audited_change.dart';
import 'package:admin/features/audit/domain/audited_writer.dart';
import 'package:admin/features/auth/domain/admin_access.dart';
import 'package:admin/features/staff/domain/staff_member.dart';
import 'package:admin/features/staff/domain/staff_repository.dart';
import 'package:core/core.dart';

/// Records audited writes instead of sending them. A write to a path in
/// [failing] throws, as a write the rules refuse would.
class RecordingAuditedWriter implements AuditedWriter {
  RecordingAuditedWriter({this.failing = const {}});

  final Set<String> failing;
  final saved = <AuditedChange>[];

  /// Documents deleted in the same write (a published draft).
  final deleted = <String>[];

  /// Who made each saved change, in order.
  final by = <Granted>[];

  @override
  Future<void> write({
    required Granted who,
    required String action,
    required String path,
    required Json after,
    Json? before,
    String? alsoDelete,
  }) async {
    if (failing.contains(path)) throw StateError('refused: $path');
    saved.add(
      AuditedChange(action: action, path: path, after: after, before: before),
    );
    by.add(who);
    if (alsoDelete != null) deleted.add(alsoDelete);
  }

  @override
  Future<List<String>> writeAll({
    required Granted who,
    required List<AuditedChange> changes,
    void Function(int done, int total)? onProgress,
  }) => commitInChunks(changes, (chunk) async {
    if (chunk.any((c) => failing.contains(c.path))) {
      throw StateError('refused');
    }
    saved.addAll(chunk);
    by.addAll([for (final _ in chunk) who]);
  }, onProgress: onProgress);
}

/// Staff roles by email, followed live; [fail] makes the record unreadable.
class FakeStaffRoleLookup implements StaffRoleLookup {
  final _roles = <String, StreamController<Object?>>{};
  final asked = <String>[];

  StreamController<Object?> _of(String email) =>
      _roles.putIfAbsent(staffRecordId(email), StreamController.broadcast);

  void setRole(String email, Object? role) => _of(email).add(role);
  void fail(String email) => _of(email).addError(StateError('denied'));

  @override
  Stream<Object?> watchRole(String email) {
    asked.add(email);
    return _of(email).stream;
  }
}

/// Uploads nothing: each file gets an id and URL from its name. A file
/// named [failing] fails.
class FakeUploader implements ImageUploader {
  FakeUploader({this.failing});

  final String? failing;
  final uploaded = <String>[];

  @override
  Future<UploadedFile> upload(Uint8List bytes, String filename) async {
    if (filename == failing) throw StateError('upload failed');
    uploaded.add(filename);
    return UploadedFile(
      publicId: 'menova/assets/$filename',
      secureUrl: 'https://example.invalid/$filename',
    );
  }
}

const testManager = Granted(
  role: AdminRole.menuManager,
  uid: 'mgr1',
  email: 'manager@example.com',
);
