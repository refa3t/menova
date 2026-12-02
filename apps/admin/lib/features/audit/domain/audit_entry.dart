import 'dart:convert';

/// One audit log entry as the owner reads it (P3-07).
class AuditEntry {
  const AuditEntry({
    required this.id,
    required this.action,
    required this.target,
    required this.by,
    this.byEmail,
    this.at,
    this.before,
    required this.after,
  });

  /// An entry as stored: [at] is the server time, already converted by the
  /// data layer. Throws when a required field is missing.
  factory AuditEntry.fromJson(
    String id,
    Map<String, dynamic> j, {
    DateTime? at,
  }) => AuditEntry(
    id: id,
    action: j['action'] as String,
    target: j['target'] as String,
    by: j['by'] as String,
    byEmail: j['byEmail'] as String?,
    at: at,
    before: (j['before'] as Map?)?.cast<String, dynamic>(),
    after: (j['after'] as Map).cast<String, dynamic>(),
  );

  final String id;
  final String action;
  final String target;
  final String by;
  final String? byEmail;
  final DateTime? at;
  final Map<String, dynamic>? before;
  final Map<String, dynamic> after;

  /// Fields that changed: key -> (before, after), as readable text. A new
  /// document lists every field.
  Map<String, (String?, String)> get changes {
    String show(Object? v) => v is String ? v : jsonEncode(v);
    final out = <String, (String?, String)>{};
    for (final e in after.entries) {
      final was = before?[e.key];
      if (before == null || jsonEncode(was) != jsonEncode(e.value)) {
        out[e.key] = (before == null ? null : show(was), show(e.value));
      }
    }
    for (final k in before?.keys ?? const <String>[]) {
      if (!after.containsKey(k)) out[k] = (show(before![k]), '—');
    }
    return out;
  }
}
