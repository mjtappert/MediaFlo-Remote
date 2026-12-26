import 'package:flutter/material.dart';

import '../data/storage.dart';

/// Whether the app follows the phone's light or dark setting, or is always one of them, as MediaFlo's
/// Settings → General → Appearance does. Follows the system until the user chooses.
class ThemeSettings extends ChangeNotifier {
  ThemeSettings(this._storage);

  static const _key = 'theme';
  final Storage _storage;
  ThemeMode _mode = ThemeMode.system;

  ThemeMode get mode => _mode;

  Future<void> load() async {
    _mode = switch (await _storage.read(_key)) {
      'light' => ThemeMode.light,
      'dark' => ThemeMode.dark,
      _ => ThemeMode.system,
    };
    notifyListeners();
  }

  Future<void> setMode(ThemeMode mode) async {
    if (mode == _mode) return;
    _mode = mode;
    notifyListeners();
    await _storage.write(_key, mode.name);
  }
}
