import 'package:flutter/foundation.dart';

import '../domain/device_profile.dart';

/// [DeviceProfile] from Flutter's target platform.
class TargetPlatformDevice implements DeviceProfile {
  const TargetPlatformDevice();

  @override
  bool get isPhone =>
      defaultTargetPlatform == TargetPlatform.android ||
      defaultTargetPlatform == TargetPlatform.iOS;
}
