/// Who the guest is to the order rules (`customerUid`).
abstract interface class GuestIdentity {
  /// The guest's id, signing them in anonymously the first time. Throws
  /// when the sign-in cannot be reached.
  Future<String> uid();
}
