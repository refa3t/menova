import 'package:flutter_riverpod/flutter_riverpod.dart';

/// The current time. A seam so that time-dependent logic (reports, «stop
/// until the end of the day», availability timers) can be tested.
typedef Clock = DateTime Function();

final clockProvider = Provider<Clock>((ref) => DateTime.now);
