import 'dart:convert';
import 'dart:math';

import '../../../core/storage/key_value_store.dart';

/// The request id of the order being sent and the content it was made for.
typedef PendingRequest = ({String id, String hash});

/// One request id per cart content, kept on the device so a re-confirm
/// after a lost reply finds the existing order instead of a duplicate
/// (CLAUDE.md 5.2).
class PendingRequestStore {
  PendingRequestStore(this._store, {Random? random})
    : _random = random ?? Random.secure();

  static const _key = 'pendingRequest.v1';
  static const _idAlphabet = 'abcdefghijklmnopqrstuvwxyz0123456789';
  static const _idLength = 20;

  final KeyValueStore _store;
  final Random _random;

  /// The saved request, or null when none is saved or it is corrupt.
  PendingRequest? load() {
    final raw = _store.read(_key);
    if (raw == null) return null;
    try {
      final saved = jsonDecode(raw) as Map<String, dynamic>;
      return (id: saved['requestId'] as String, hash: saved['hash'] as String);
    } on Object {
      return null;
    }
  }

  /// The saved id when it was made for [hash]; otherwise a new id, saved
  /// for [hash] in place of the old one.
  String idFor(String hash) {
    final saved = load();
    if (saved != null && saved.hash == hash) return saved.id;
    final id = List.generate(
      _idLength,
      (_) => _idAlphabet[_random.nextInt(_idAlphabet.length)],
    ).join();
    _store.write(_key, jsonEncode({'hash': hash, 'requestId': id}));
    return id;
  }

  void clear() => _store.delete(_key);
}
