/// The device the builder runs on, as far as the add animation cares.
abstract interface class DeviceProfile {
  /// A phone (or tablet) browser: its GPU pays for every blur and layer, so
  /// the animation draws its lighter version (`AnimStepInput.lite`).
  bool get isPhone;
}
