import 'package:core/core.dart';

/// Price caps the admin may set (owner decision), in piasters (1 EGP = 100).
/// The Firestore rules enforce the same values (`maxProductPrice()`,
/// `maxOptionDelta()`, `maxExtraPrice()` and the per-product counts in
/// firestore.rules, which cannot share this code): change both together.
abstract final class PriceCaps {
  /// A product's price for any size (its base price plus that size's
  /// delta, deltas never negative): above zero and at most 1000 EGP.
  static const Piasters maxProductPrice = 100000;

  /// An option's price delta (e.g. stuffed crust): 0 to 200 EGP.
  static const Piasters maxOptionDelta = 20000;

  /// An ingredient's extra price: above zero and at most 200 EGP.
  static const Piasters maxExtraPrice = 20000;

  /// The most size and option prices one product may hold: the rules have
  /// no loops, so they check each entry one by one up to these counts. Every
  /// definition must stay within them (tested on the bundled definitions).
  static const int maxSizePrices = 6;
  static const int maxOptionPrices = 8;
}

/// [p] in whole pounds, for an issue's message.
String egp(Piasters p) => '${p ~/ 100} EGP';
