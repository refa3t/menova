/// The sound staff hear when a new order arrives (P1-F02).
abstract interface class NewOrderAlert {
  /// The staff's one tap that turns sound on. Must be called directly from
  /// the tap handler: browsers only unlock audio inside a user gesture.
  Future<void> enable();

  /// Rings once. Best effort: never throws.
  Future<void> play();
}

/// One way of making the alert sound.
abstract interface class AlertPlayer {
  /// Called synchronously from the staff's tap so the browser lets this
  /// player sound later without a gesture (iOS Safari needs this).
  void prime();

  /// Completes once playback has started; throws if it cannot play.
  Future<void> play();
}
