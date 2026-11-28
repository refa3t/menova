import 'dart:convert';

import 'package:core/core.dart';

import '../../../core/storage/key_value_store.dart';

/// The guest's details, kept on their device for the next order (P1-E04).
class GuestStorage {
  const GuestStorage(this._store);

  static const _key = 'guest.v1';

  final KeyValueStore _store;

  /// The saved guest, or null when none is saved or it is corrupt.
  GuestCustomer? load() {
    final raw = _store.read(_key);
    if (raw == null) return null;
    try {
      return GuestCustomer.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } on Object {
      return null;
    }
  }

  void save(GuestCustomer guest) =>
      _store.write(_key, jsonEncode(guest.toJson()));
}
