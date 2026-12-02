import 'package:core/core.dart';

import 'order_alerts.dart';

/// Remembers the orders already on the board so each snapshot yields only
/// the `new` orders that just arrived. The first snapshot seeds it without
/// reporting anything, so opening the board does not ring.
class NewOrderTracker {
  Set<String>? _seen;

  /// The ids in [current] that should ring the alert.
  Set<String> arrived(List<Order> current) {
    final fresh = newOrderIds(_seen, current);
    _seen = {for (final o in current) o.id};
    return fresh;
  }
}
