import 'package:core/core.dart';

/// One staff change to an order: the field, its new wire value, and the
/// history entry recording who made it and when (D-INFRA-01 = B).
class OrderChange {
  const OrderChange._(this.field, this.value, this.entry);

  /// A status change; a cancel carries its [reason].
  factory OrderChange.status(
    OrderStatus to, {
    required String by,
    required DateTime at,
    String? reason,
  }) => OrderChange._logged('status', to.wire, by, at, reason);

  /// A payment change, independent of the status.
  factory OrderChange.payment(
    PaymentStatus to, {
    required String by,
    required DateTime at,
  }) => OrderChange._logged('paymentStatus', to.name, by, at, null);

  factory OrderChange._logged(
    String field,
    String value,
    String by,
    DateTime at,
    String? reason,
  ) => OrderChange._(
    field,
    value,
    StatusChange(
      field: field,
      value: value,
      by: by,
      at: at.toUtc().toIso8601String(),
      reason: reason,
    ),
  );

  final String field;
  final String value;
  final StatusChange entry;
}
