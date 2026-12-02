import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/firestore_day_orders.dart';
import '../domain/order_history.dart';

/// Every order placed on the local day of the key (any status), newest
/// first, live.
final dayOrdersProvider = StreamProvider.autoDispose
    .family<List<DayOrder>, DateTime>(
      (ref, day) => ref.watch(dayOrdersReaderProvider).watchDay(day),
    );
