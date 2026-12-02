import 'package:flutter_riverpod/flutter_riverpod.dart';

/// The current time. Read through [clockProvider] so availability, order
/// timestamps and offer windows can be tested at a fixed moment.
abstract interface class Clock {
  DateTime now();
}

/// The device's clock.
class SystemClock implements Clock {
  const SystemClock();

  @override
  DateTime now() => DateTime.now();
}

final clockProvider = Provider<Clock>((ref) => const SystemClock());
