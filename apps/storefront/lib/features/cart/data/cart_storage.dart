import 'dart:convert';

import '../../../core/storage/key_value_store.dart';
import '../domain/cart.dart';

/// Keeps the cart on the device so it survives a reload (P1-E03). Prices
/// are never saved: they are computed live.
class CartStorage {
  const CartStorage(this._store);

  static const _key = 'cart.v1';

  final KeyValueStore _store;

  /// The saved cart; empty when none is saved or the entry is corrupt.
  Cart load() {
    final raw = _store.read(_key);
    if (raw == null) return Cart.empty;
    try {
      return Cart.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } on Object {
      return Cart.empty;
    }
  }

  void save(Cart cart) => _store.write(_key, jsonEncode(cart.toJson()));
}
