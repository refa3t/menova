import 'package:core/core.dart';

import '../../../core/analytics/analytics.dart';
import 'cart_writer.dart';

/// What committing a built item did.
enum CommitResult {
  /// The edited cart line was updated in place.
  lineUpdated,

  /// A new item was added to the cart.
  added,
}

/// Commits what the builder built to the cart, in one atomic step, before
/// any animation runs (ARC-07), and reports a new item (P1-H07).
class AddToCart {
  const AddToCart({required CartWriter cart, required Analytics analytics})
    : _cart = cart,
      _analytics = analytics;

  final CartWriter _cart;
  final Analytics _analytics;

  /// Updates the edited line [lineId] if the cart still holds it, else adds
  /// [selection] as a new item. [total] is its price, when known.
  CommitResult commit(Selection selection, {String? lineId, int? total}) {
    if (lineId != null && _cart.hasLine(lineId)) {
      _cart.replace(lineId, selection);
      return CommitResult.lineUpdated;
    }
    _cart.add(selection);
    _analytics.event('add_to_cart', {
      ...AppEvents.item(selection.productId, selection.categoryId),
      'currency': AppEvents.currency,
      if (total != null) 'value': AppEvents.pounds(total),
      'source': 'builder',
    });
    return CommitResult.added;
  }
}
