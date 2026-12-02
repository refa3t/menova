import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../core/time/clock.dart';
import '../domain/order_timing.dart';

/// The board's one periodic timer: every [OrderTiming.tick] it publishes the
/// current time, and only the widgets listening to it (the timer badges and
/// the late count) rebuild. Cards do not run timers of their own.
class BoardClock extends ValueNotifier<DateTime> {
  BoardClock(this._clock, {Duration every = OrderTiming.tick})
    : super(_clock.now()) {
    _timer = Timer.periodic(every, (_) => value = _clock.now());
  }

  final Clock _clock;
  late final Timer _timer;

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }
}
