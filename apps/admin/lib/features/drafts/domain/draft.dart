import 'package:core/core.dart';

/// What a draft can change (P3-09, owner choice: products and ingredient
/// prices).
enum DraftKind {
  product('products', 'saveProduct'),
  ingredient('ingredients', 'saveIngredient');

  const DraftKind(this.collection, this.auditAction);
  final String collection;

  /// The audit action of publishing a draft of this kind (the same as a
  /// direct save).
  final String auditAction;

  static DraftKind? ofTarget(String target) {
    for (final k in values) {
      if (target.startsWith('${k.collection}/')) return k;
    }
    return null;
  }
}

/// A change to one product or ingredient saved for later (P3-09): only the
/// fields that differ from the live record, with their live values at the
/// time. Customers see nothing until an admin publishes it.
class Draft {
  const Draft({
    required this.target,
    required this.kind,
    required this.changes,
    this.base,
    this.isNew = false,
    this.by,
    this.byEmail,
    this.at,
  });

  /// `products/{id}` or `ingredients/{id}`.
  final String target;
  final DraftKind kind;

  /// New values of the changed fields (the whole record when [isNew]).
  final Json changes;

  /// The live values of those fields when the draft was saved.
  final Json? base;
  final bool isNew;
  final String? by;
  final String? byEmail;
  final DateTime? at;

  /// A stored draft, or null when it does not read (it is then skipped,
  /// not fatal to the list). [at] is the server time, already converted.
  static Draft? tryParse(Json data, {DateTime? at}) {
    if ((data['target'], data['changes']) case (
      final String target,
      final Map changes,
    )) {
      if (DraftKind.ofTarget(target) case final kind?) {
        return Draft(
          target: target,
          kind: kind,
          changes: changes.cast<String, dynamic>(),
          base: (data['base'] as Map?)?.cast<String, dynamic>(),
          isNew: data['isNew'] as bool? ?? false,
          by: data['by'] as String?,
          byEmail: data['byEmail'] as String?,
          at: at,
        );
      }
    }
    return null;
  }

  String get id => draftIdFor(target);
  String get recordId => target.substring(target.indexOf('/') + 1);

  /// The record once published: the live one with the changes on top, so
  /// fields changed live meanwhile (availability) are kept.
  Json applyTo(Json? live) => {...?live, ...changes}
    // A field the draft cleared (null) is left out, as a full save would.
    ..removeWhere((k, v) => v == null && changes.containsKey(k));

  /// Changed fields whose live value moved since the draft was saved:
  /// publishing replaces them.
  List<String> conflictsWith(Json? live) => [
    if (base case final b?)
      for (final k in changes.keys)
        if (b.containsKey(k) && !jsonEquals(live?[k], b[k])) k,
  ];
}

/// The record an edit page opens: [live] with [draft] on top, or [live]
/// alone when there is no draft or it no longer reads.
T? withDraft<T>(
  T? live,
  Draft? draft, {
  required T Function(Json json) fromJson,
  required Json Function(T record) toJson,
}) {
  if (draft == null) return live;
  try {
    return fromJson(draft.applyTo(live == null ? null : toJson(live)));
  } on Object {
    return live;
  }
}

/// The pending draft of [target] among [drafts], if any.
Draft? draftOf(Iterable<Draft> drafts, String target) =>
    drafts.where((d) => d.target == target).firstOrNull;

/// Newest first; a draft without a time sorts last.
int compareDraftsNewestFirst(Draft a, Draft b) =>
    (b.at ?? DateTime(0)).compareTo(a.at ?? DateTime(0));

/// One draft per record: its document id.
String draftIdFor(String target) => target.replaceAll('/', '__');

/// The fields of [edited] that differ from [live] (every field for a new
/// record), and the live values of those fields. An optional field the
/// edit cleared (absent from [edited]) is a change to null.
({Json changes, Json? base}) diffRecord(Json? live, Json edited) {
  if (live == null) return (changes: edited, base: null);
  final changes = <String, dynamic>{
    for (final e in edited.entries)
      if (!jsonEquals(live[e.key], e.value)) e.key: e.value,
    for (final k in live.keys)
      if (!edited.containsKey(k) && live[k] != null) k: null,
  };
  return (changes: changes, base: {for (final k in changes.keys) k: live[k]});
}

/// Deep equality of JSON values; map key order does not matter.
bool jsonEquals(Object? a, Object? b) {
  if (a is Map && b is Map) {
    if (a.length != b.length) return false;
    for (final e in a.entries) {
      if (!b.containsKey(e.key) || !jsonEquals(e.value, b[e.key])) {
        return false;
      }
    }
    return true;
  }
  if (a is List && b is List) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (!jsonEquals(a[i], b[i])) return false;
    }
    return true;
  }
  if (a is num && b is num) return a == b;
  return a == b;
}
