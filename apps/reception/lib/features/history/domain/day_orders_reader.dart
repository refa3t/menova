import 'order_history.dart';

/// Every order placed on one local day (any status), newest first, live.
abstract interface class DayOrdersReader {
  Stream<List<DayOrder>> watchDay(DateTime day);
}
