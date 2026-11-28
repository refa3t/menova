import 'package:shared_preferences/shared_preferences.dart';

import '../key_value_store.dart';

/// [KeyValueStore] on `shared_preferences` (localStorage on the web).
class SharedPreferencesStore implements KeyValueStore {
  const SharedPreferencesStore(this._prefs);

  final SharedPreferences _prefs;

  @override
  String? read(String key) => _prefs.getString(key);

  @override
  Future<void> write(String key, String value) => _prefs.setString(key, value);

  @override
  Future<void> delete(String key) => _prefs.remove(key);
}
