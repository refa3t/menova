import 'menu.dart';

/// Where the public menu comes from.
abstract interface class MenuRepository {
  /// The raw collections; [MenuSource.at] decides availability. With
  /// [fromServer] the local cache is skipped (used to re-price the cart
  /// right before an order is sent, so availability is decided then).
  Future<MenuSource> loadSource({bool fromServer = false});
}
