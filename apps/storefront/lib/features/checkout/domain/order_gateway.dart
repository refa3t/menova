import 'package:core/core.dart';

/// Result of sending an order (CLAUDE.md 5.2).
sealed class SubmitResult {
  const SubmitResult();
}

/// Created now, or already existed with the same content (lost reply).
class Submitted extends SubmitResult {
  const Submitted(this.orderId, {required this.alreadyExisted});
  final String orderId;
  final bool alreadyExisted;
}

/// The id exists with different content (scenario 5).
class Conflict extends SubmitResult {
  const Conflict();
}

/// Not reached / not confirmed (offline, timeout). Retry with the same id.
class NotConfirmed extends SubmitResult {
  const NotConfirmed();
}

/// The order's offer was refused (a coupon ran out, an offer ended or
/// changed) just before it was sent: nothing was written.
class OfferUnavailable extends SubmitResult {
  const OfferUnavailable();
}

/// Where orders are written and looked up. Implemented by Firestore in the
/// app and by an in-memory fake in tests.
abstract interface class OrderGateway {
  /// Writes [order] once, keyed by its requestId. Network and rule
  /// failures come back as [NotConfirmed], [Conflict] or
  /// [OfferUnavailable], not as exceptions.
  Future<SubmitResult> submit(Order order);

  /// The payloadHash of an existing order, null if none, or throws when
  /// the server cannot be reached.
  Future<String?> find(String requestId);
}

/// The decision taken inside the transaction (CLAUDE.md 5.2 step 4).
SubmitResult decideExisting({
  required String? existingHash,
  required Order order,
}) => existingHash == null
    ? Submitted(order.requestId, alreadyExisted: false)
    : existingHash == order.payloadHash
    ? Submitted(order.requestId, alreadyExisted: true)
    : const Conflict();
