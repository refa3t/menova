import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/analytics/analytics.dart';
import '../data/cart_controller_writer.dart';
import '../data/target_platform_device.dart';
import '../domain/add_to_cart.dart';
import '../domain/cart_writer.dart';
import '../domain/device_profile.dart';

/// The cart as the builder writes to it.
final cartWriterProvider = Provider<CartWriter>(CartControllerWriter.new);

/// The device the builder runs on.
final deviceProfileProvider = Provider<DeviceProfile>(
  (ref) => const TargetPlatformDevice(),
);

/// Commits a built item to the cart and reports it.
final addToCartProvider = Provider<AddToCart>(
  (ref) => AddToCart(
    cart: ref.watch(cartWriterProvider),
    analytics: ref.watch(analyticsProvider),
  ),
);
