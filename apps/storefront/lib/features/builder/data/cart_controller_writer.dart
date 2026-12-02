import 'package:core/core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../cart/presentation/cart_providers.dart';
import '../domain/cart_writer.dart';

/// [CartWriter] over the app's cart ([cartProvider]).
class CartControllerWriter implements CartWriter {
  const CartControllerWriter(this._ref);

  final Ref _ref;

  @override
  bool hasLine(String lineId) => _ref.read(cartProvider).line(lineId) != null;

  @override
  void add(Selection selection) =>
      _ref.read(cartProvider.notifier).add(selection);

  @override
  void replace(String lineId, Selection selection) =>
      _ref.read(cartProvider.notifier).replace(lineId, selection);
}
