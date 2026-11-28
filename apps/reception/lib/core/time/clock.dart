import 'package:flutter_riverpod/flutter_riverpod.dart';

/// The wall clock, so time-dependent code (board timers, the history's
/// "today", change-log entries) can be tested with a fixed time.
abstract interface class Clock {
  DateTime now();
}

/// The device's clock.
class SystemClock implements Clock {
  const SystemClock();

  @override
  DateTime now() => DateTime.now();
}

/// The clock every feature reads; overridden in tests.
final clockProvider = Provider<Clock>((ref) => const SystemClock());
