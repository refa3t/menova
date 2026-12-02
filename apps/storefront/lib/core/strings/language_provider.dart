import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../storage/storage_providers.dart';
import 'app_strings.dart';

/// The chosen display language, saved on the device. English by default.
final languageProvider = NotifierProvider<LanguageController, AppLanguage>(
  LanguageController.new,
);

class LanguageController extends Notifier<AppLanguage> {
  static const _key = 'language.v1';

  @override
  AppLanguage build() {
    final saved = ref.read(keyValueStoreProvider).read(_key);
    return AppLanguage.values.where((l) => l.code == saved).firstOrNull ??
        AppLanguage.en;
  }

  void toggle() {
    state = state == AppLanguage.en ? AppLanguage.ar : AppLanguage.en;
    ref.read(keyValueStoreProvider).write(_key, state.code);
  }
}
