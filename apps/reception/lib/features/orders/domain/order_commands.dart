import 'package:core/core.dart';

import '../../../core/time/clock.dart';
import '../../auth/domain/staff_auth.dart';
import 'order_change.dart';
import 'order_repository.dart';

/// What staff do to an order from the board: each command records who and
/// when, and is written through [OrderActions].
class OrderCommands {
  const OrderCommands({
    required OrderActions actions,
    required StaffIdentity staff,
    required Clock clock,
  }) : _actions = actions,
       _staff = staff,
       _clock = clock;

  final OrderActions _actions;
  final StaffIdentity _staff;
  final Clock _clock;

  Future<void> setStatus(Order order, OrderStatus to, {String? reason}) =>
      _actions.apply(
        order.id,
        OrderChange.status(
          to,
          by: _staff.currentUid,
          at: _clock.now(),
          reason: reason,
        ),
      );

  Future<void> setPayment(Order order, PaymentStatus to) => _actions.apply(
    order.id,
    OrderChange.payment(to, by: _staff.currentUid, at: _clock.now()),
  );
}
