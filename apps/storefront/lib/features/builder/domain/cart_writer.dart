import 'package:core/core.dart';

/// What the builder needs from the cart: write the item it built (ARC-07),
/// nothing else.
abstract interface class CartWriter {
  /// Whether the cart still holds the line [lineId].
  bool hasLine(String lineId);

  /// Adds [selection] as a new item, in one atomic step.
  void add(Selection selection);

  /// Replaces the line [lineId] with [selection], without duplicating it
  /// (AC-18).
  void replace(String lineId, Selection selection);
}
