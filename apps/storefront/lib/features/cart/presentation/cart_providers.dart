import 'dart:math';

import 'package:core/core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/storage/storage_providers.dart';
import '../../../core/time/clock.dart';
import '../data/cart_storage.dart';
import '../domain/cart.dart';

// Older imports read the storage handle from here.
export '../../../core/storage/storage_providers.dart'
    show sharedPreferencesProvider;

final cartStorageProvider = Provider<CartStorage>(
  (ref) => CartStorage(ref.watch(keyValueStoreProvider)),
);

final cartProvider = NotifierProvider<CartController, Cart>(CartController.new);

class CartController extends Notifier<Cart> {
  final _random = Random();

  CartStorage get _storage => ref.read(cartStorageProvider);

  /// Restores the saved cart (P1-E03).
  @override
  Cart build() => _storage.load();

  @override
  set state(Cart value) {
    super.state = value;
    _storage.save(value);
  }

  /// Adds the item in a single atomic step, before any animation runs
  /// (ARC-07). Returns the new line id.
  String add(Selection selection, {int qty = 1}) {
    final stamp = ref.read(clockProvider).now().microsecondsSinceEpoch;
    final id = '$stamp-${_random.nextInt(0x7fffffff)}';
    state = state.add(CartLine(lineId: id, selection: selection, qty: qty));
    // An identical line absorbs the new one: return the line that holds it.
    return state.lines.firstWhere((l) => l.selection == selection).lineId;
  }

  /// Updates an existing line without duplicating it (AC-18).
  void replace(String lineId, Selection selection) =>
      state = state.replace(lineId, selection);

  void setQty(String lineId, int qty) => state = state.setQty(lineId, qty);

  void remove(String lineId) => state = state.remove(lineId);

  void clear() => state = Cart.empty;
}
