import 'package:core/core.dart';
import 'package:storefront/core/storage/key_value_store.dart';
import 'package:storefront/core/time/clock.dart';
import 'package:storefront/features/checkout/domain/guest_identity.dart';
import 'package:storefront/features/delivery/domain/delivery_services.dart';

/// Device storage kept in memory.
class InMemoryKeyValueStore implements KeyValueStore {
  InMemoryKeyValueStore([Map<String, String>? initial])
    : values = {...?initial};

  final Map<String, String> values;

  @override
  String? read(String key) => values[key];

  @override
  Future<void> write(String key, String value) async => values[key] = value;

  @override
  Future<void> delete(String key) async => values.remove(key);
}

/// A clock that stays where it is set.
class FixedClock implements Clock {
  FixedClock(this.time);

  DateTime time;

  @override
  DateTime now() => time;
}

/// A guest who is already signed in.
class FakeGuestIdentity implements GuestIdentity {
  const FakeGuestIdentity([this.id = 'guest-1']);

  final String id;

  @override
  Future<String> uid() async => id;
}

/// Store settings as the server has them now.
class FakeStoreSettings implements StoreSettingsRepository {
  FakeStoreSettings(this.settings);

  StoreSettings settings;

  @override
  Future<StoreSettings> load() async => settings;
}
