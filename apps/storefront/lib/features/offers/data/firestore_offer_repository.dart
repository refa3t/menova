import 'package:cloud_firestore/cloud_firestore.dart'
    show FirebaseFirestore, GetOptions, Source;
import 'package:core/core.dart';

import '../domain/offer_repositories.dart';

/// Automatic offers from the `offers` collection.
class FirestoreOfferRepository implements OfferRepository {
  const FirestoreOfferRepository(this._db);

  final FirebaseFirestore _db;

  @override
  Stream<List<Offer>> watchActive() => _db
      .collection('offers')
      .where('isActive', isEqualTo: true)
      .snapshots()
      .map((s) => [for (final d in s.docs) Offer.fromJson(d.data())]);

  @override
  Future<List<Offer>> activeFromServer() async {
    final s = await _db
        .collection('offers')
        .where('isActive', isEqualTo: true)
        .get(const GetOptions(source: Source.server));
    return [for (final d in s.docs) Offer.fromJson(d.data())];
  }
}

/// Coupons from the `coupons` collection, one document per code.
class FirestoreCouponRepository implements CouponRepository {
  const FirestoreCouponRepository(this._db);

  final FirebaseFirestore _db;

  @override
  Future<Offer?> coupon(String code, {bool fromServer = false}) async {
    final snap = await _db
        .collection('coupons')
        .doc(code)
        .get(
          GetOptions(
            source: fromServer ? Source.server : Source.serverAndCache,
          ),
        );
    final data = snap.data();
    return data == null ? null : Offer.fromJson(data);
  }
}
