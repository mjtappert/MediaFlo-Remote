import 'package:material_ui/material_ui.dart';

import '../data/storage.dart';

/// How buttons with an icon show their name, as MediaFlo's Settings → General → Appearance → Button labels.
enum ButtonLabels { labels, icons, adaptive }

/// The app's appearance, as MediaFlo's Settings → General → Appearance: the theme follows the phone's light or dark
/// setting or is fixed, and buttons show icons and labels, icons only, or labels while they fit.
class ThemeSettings extends ChangeNotifier {
  ThemeSettings(this._storage);

  static const _key = 'theme';
  static const _labelsKey = 'buttonLabels';
  final Storage _storage;
  ThemeMode _mode = ThemeMode.system;
  ButtonLabels _labels = ButtonLabels.labels;

  ThemeMode get mode => _mode;
  ButtonLabels get buttonLabels => _labels;

  Future<void> load() async {
    _mode = switch (await _storage.read(_key)) {
      'light' => ThemeMode.light,
      'dark' => ThemeMode.dark,
      _ => ThemeMode.system,
    };
    _labels = switch (await _storage.read(_labelsKey)) {
      'icons' => ButtonLabels.icons,
      'adaptive' => ButtonLabels.adaptive,
      _ => ButtonLabels.labels,
    };
    notifyListeners();
  }

  Future<void> setButtonLabels(ButtonLabels labels) async {
    if (labels == _labels) return;
    _labels = labels;
    notifyListeners();
    await _storage.write(_labelsKey, labels.name);
  }

  Future<void> setMode(ThemeMode mode) async {
    if (mode == _mode) return;
    _mode = mode;
    notifyListeners();
    await _storage.write(_key, mode.name);
  }
}
