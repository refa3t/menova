import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:core/core.dart';

import '../domain/offer_list.dart';
import '../domain/offers_reader.dart';

class FirestoreOffersReader implements OffersReader {
  FirestoreOffersReader(this._db);

  final FirebaseFirestore _db;

  @override
  Stream<List<Offer>> watch(OfferList list) => _db
      .collection(list.collection)
      .snapshots()
      .map((s) => [for (final d in s.docs) Offer.fromJson(d.data())]);

  /// A Firestore auto id from the `offers` collection.
  @override
  String newOfferId() => _db.collection(OfferList.auto.collection).doc().id;
}
