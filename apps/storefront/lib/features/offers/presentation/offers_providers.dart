import 'package:core/core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/offer_repositories.dart';

/// Automatic offers; provided by `main` (Firestore).
final offerRepositoryProvider = Provider<OfferRepository>(
  (ref) => throw UnimplementedError('Provided by main()'),
);

/// Coupons by code; provided by `main` (Firestore).
final couponRepositoryProvider = Provider<CouponRepository>(
  (ref) => throw UnimplementedError('Provided by main()'),
);

/// The automatic offers switched on, live (P3-09).
final activeOffersProvider = StreamProvider<List<Offer>>(
  (ref) => ref.watch(offerRepositoryProvider).watchActive(),
);

/// The live automatic offers and the guest's coupon straight from the
/// server (never the cache), to check the discount again before sending.
final freshOffersProvider = Provider<Future<List<Offer>> Function()>(
  (ref) => () async {
    final code = couponOf(ref.read(couponProvider))?.code;
    return [
      ...await ref.read(offerRepositoryProvider).activeFromServer(),
      if (code != null)
        ?await ref
            .read(couponRepositoryProvider)
            .coupon(code, fromServer: true),
    ];
  },
);

/// The coupon the guest typed (P3-09).
sealed class CouponState {
  const CouponState();
}

class NoCoupon extends CouponState {
  const NoCoupon();
}

class CouponChecking extends CouponState {
  const CouponChecking();
}

class CouponFound extends CouponState {
  const CouponFound(this.coupon);
  final Offer coupon;
}

class CouponNotFound extends CouponState {
  const CouponNotFound();
}

/// Could not be checked (offline).
class CouponFailed extends CouponState {
  const CouponFailed();
}

/// Kept while the guest moves between the cart and checkout; cleared once
/// the order is placed.
final couponProvider = NotifierProvider<CouponController, CouponState>(
  CouponController.new,
);

class CouponController extends Notifier<CouponState> {
  @override
  CouponState build() => const NoCoupon();

  Future<void> apply(String typed) async {
    final code = couponCode(typed);
    if (code == null) {
      state = const CouponNotFound();
      return;
    }
    state = const CouponChecking();
    try {
      final c = await ref.read(couponRepositoryProvider).coupon(code);
      state = c == null ? const CouponNotFound() : CouponFound(c);
    } on Object {
      state = const CouponFailed();
    }
  }

  /// The coupon as the server has it now (it may have changed or run out).
  void refreshed(Offer? coupon) =>
      state = coupon == null ? const CouponNotFound() : CouponFound(coupon);

  void clear() => state = const NoCoupon();
}

/// The guest's coupon when one was found.
Offer? couponOf(CouponState s) => switch (s) {
  CouponFound(:final coupon) => coupon,
  _ => null,
};
