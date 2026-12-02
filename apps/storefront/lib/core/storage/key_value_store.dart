/// Small string values kept on the guest's device (cart, language, guest
/// details, the pending order's request id).
abstract interface class KeyValueStore {
  /// The value saved under [key], or null when none is.
  String? read(String key);

  Future<void> write(String key, String value);

  Future<void> delete(String key);
}
