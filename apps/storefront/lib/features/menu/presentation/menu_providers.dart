import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show ProviderOrFamily;

import '../../../core/time/clock.dart';
import '../domain/menu.dart';
import '../domain/menu_repository.dart';

/// Where the menu is read from; provided by `main` (Firestore).
final menuRepositoryProvider = Provider<MenuRepository>(
  (ref) => throw UnimplementedError('Provided by main()'),
);

/// The raw menu collections, loaded once (see [reloadMenu]).
final menuSourceProvider = FutureProvider<MenuSource>(
  (ref) => ref.watch(menuRepositoryProvider).loadSource(),
);

/// The time the shown menu decides availability for. It only moves when a
/// record stopped until a time comes back ([menuProvider] schedules one
/// timer for the earliest), never by polling.
final availabilityClockProvider = NotifierProvider<AvailabilityClock, DateTime>(
  AvailabilityClock.new,
);

class AvailabilityClock extends Notifier<DateTime> {
  @override
  DateTime build() => ref.read(clockProvider).now();

  void tick() => state = ref.read(clockProvider).now();
}

/// Longest single wait: a far-off time is reached in steps, as browsers
/// fire overlong timers at once.
const _maxWait = Duration(hours: 12);

/// The menu as it stands at [availabilityClockProvider]. When a product or
/// ingredient stopped until a time is pending, one timer moves the clock
/// then, and the menu (cards, builder, cart) updates without a reload.
final menuProvider = FutureProvider<Menu>((ref) async {
  final now = ref.watch(availabilityClockProvider);
  final source = await ref.watch(menuSourceProvider.future);
  final menu = source.at(now);
  if (menu.nextAvailabilityChange case final next?) {
    final timer = Timer(
      _waitUntil(next, ref.read(clockProvider).now()),
      () => ref.read(availabilityClockProvider.notifier).tick(),
    );
    ref.onDispose(timer.cancel);
  }
  return menu;
});

Duration _waitUntil(DateTime next, DateTime now) {
  final wait = next.difference(now);
  if (wait.isNegative) return Duration.zero;
  return wait > _maxWait ? _maxWait : wait;
}

/// The menu straight from the server (never the cache), seen now: used to
/// re-price the cart right before an order is sent.
final freshMenuProvider = Provider<Future<Menu> Function()>(
  (ref) => () async {
    final source = await ref
        .read(menuRepositoryProvider)
        .loadSource(fromServer: true);
    return source.at(ref.read(clockProvider).now());
  },
);

/// Loads the menu again from Firestore (retry, corrected prices).
void reloadMenu(void Function(ProviderOrFamily provider) invalidate) {
  invalidate(menuSourceProvider);
  invalidate(menuProvider);
}
