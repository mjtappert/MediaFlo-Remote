import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';
import 'data/computer_store.dart';
import 'data/storage.dart';
import 'state/app_prefs.dart';
import 'state/theme_settings.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = PrefsStorage(await SharedPreferences.getInstance());
  final computers = ComputerStore(SecureStorage());
  final theme = ThemeSettings(prefs);
  final appPrefs = AppPrefs(prefs);
  await Future.wait([computers.load(), theme.load(), appPrefs.load()]);
  runApp(MediaFloRemoteApp(computers: computers, themeSettings: theme, prefs: appPrefs));
}
