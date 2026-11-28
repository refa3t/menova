import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'data/shared_preferences_store.dart';
import 'key_value_store.dart';

/// The platform storage handle, provided by `main` once it is ready (and by
/// tests with mock values).
final sharedPreferencesProvider = Provider<SharedPreferences>(
  (ref) => throw UnimplementedError('Provided by main()'),
);

/// Device storage as the app uses it. Override it to keep values in memory.
final keyValueStoreProvider = Provider<KeyValueStore>(
  (ref) => SharedPreferencesStore(ref.watch(sharedPreferencesProvider)),
);
