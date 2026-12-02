import 'package:core/core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/data/firebase_providers.dart';
import '../domain/offer_list.dart';
import '../domain/offers_reader.dart';
import 'firestore_offers.dart';

final offersReaderProvider = Provider<OffersReader>(
  (ref) => FirestoreOffersReader(ref.watch(firestoreProvider)),
);

/// Automatic offers (`offers`) or coupons (`coupons`), live, by name.
final offersProvider = StreamProvider.family<List<Offer>, OfferList>(
  (ref, list) => ref
      .watch(offersReaderProvider)
      .watch(list)
      .map((all) => [...all]..sort((a, b) => a.name.compareTo(b.name))),
);
