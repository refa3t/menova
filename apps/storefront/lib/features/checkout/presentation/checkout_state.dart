import '../domain/price_diff.dart';

/// Checkout states (CLAUDE.md 5.2 and its UI states).
sealed class CheckoutState {
  const CheckoutState();
}

class CheckoutIdle extends CheckoutState {
  const CheckoutIdle();
}

/// Sending; the confirm button is locked (scenario 6).
class CheckoutSending extends CheckoutState {
  const CheckoutSending({required this.checking});

  /// True when re-asking about an earlier, unconfirmed attempt.
  final bool checking;
}

/// "بانتظار الإرسال": not confirmed; retry reuses the same request id.
class CheckoutPending extends CheckoutState {
  const CheckoutPending();
}

/// Prices or availability changed (scenarios 4 and 9).
class CheckoutPriceChanged extends CheckoutState {
  const CheckoutPriceChanged(this.diffs);
  final List<PriceDiff> diffs;
}

class CheckoutConflict extends CheckoutState {
  const CheckoutConflict();
}

class CheckoutDone extends CheckoutState {
  const CheckoutDone(this.orderId);
  final String orderId;
}
