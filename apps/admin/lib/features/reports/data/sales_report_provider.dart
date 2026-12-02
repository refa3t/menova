import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/data/firebase_providers.dart';
import '../../../core/domain/clock.dart';
import '../domain/placed_orders_reader.dart';
import '../domain/sales_report.dart';
import 'firestore_orders.dart';

/// Report periods offered to the owner, in days.
const reportPeriods = [7, 30, 90];

final placedOrdersReaderProvider = Provider<PlacedOrdersReader>(
  (ref) => FirestorePlacedOrdersReader(ref.watch(firestoreProvider)),
);

/// The sales report for the last [days] days (P3-08): one read of the
/// period's orders by the server time they were placed (no live listener;
/// the screen refreshes on demand).
final salesReportProvider = FutureProvider.autoDispose.family<SalesReport, int>(
  (ref, days) async {
    final period = lastDays(ref.read(clockProvider)(), days);
    final orders = await ref
        .read(placedOrdersReaderProvider)
        .placedBetween(period.from, period.to);
    return SalesReport.build(
      orders.placed,
      from: period.from,
      to: period.to,
      unreadable: orders.unreadable,
    );
  },
);
