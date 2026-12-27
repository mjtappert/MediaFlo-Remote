import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'data/computer.dart';
import 'data/computer_store.dart';
import 'data/storage.dart';
import 'state/app_prefs.dart';
import 'state/connection.dart';
import 'state/theme_settings.dart';
import 'theme/mf_colors.dart';
import 'theme/mf_theme.dart';
import 'theme/widgets.dart';
import 'ui/home_page.dart';

/// The app, given its stores so tests can supply their own.
class MediaFloRemoteApp extends StatelessWidget {
  MediaFloRemoteApp({super.key, required this.computers, required this.themeSettings, AppPrefs? prefs, this.connectionFor, this.fontFallback})
      : prefs = prefs ?? AppPrefs(MemoryStorage());

  final ComputerStore computers;
  final ThemeSettings themeSettings;

  /// The app's own choices, such as notifications; kept in memory when none are given, as in tests.
  final AppPrefs prefs;
  final RemoteConnection Function(Computer computer)? connectionFor;

  /// Fonts for characters the platform font lacks; the screenshot renderer passes one.
  final List<String>? fontFallback;

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: computers),
        ChangeNotifierProvider.value(value: themeSettings),
        ChangeNotifierProvider.value(value: prefs),
      ],
      child: Consumer2<ThemeSettings, AppPrefs>(
        builder: (context, settings, prefs, _) => MaterialApp(
          title: 'MediaFlo Remote',
          debugShowCheckedModeBanner: false,
          // Following the computer's theme: its own colors, such as an Omarchy theme's, when it sends them (MediaFlo
          // 1.19.1), in both slots so light or dark matches it too.
          theme: buildMfTheme(computerColors(prefs) ?? MfColors.lightTheme, fontFallback: fontFallback),
          darkTheme: buildMfTheme(computerColors(prefs) ?? MfColors.darkTheme, fontFallback: fontFallback),
          // Following the computer's theme while connected, when chosen and it says which; otherwise the app's own.
          themeMode: prefs.themeFromComputer && prefs.computerTheme.isNotEmpty
              ? (prefs.computerTheme == 'dark' ? ThemeMode.dark : ThemeMode.light)
              : settings.mode,
          builder: (context, child) => MfButtonLabels(mode: settings.buttonLabels, child: child!),
          home: HomePage(connectionFor: connectionFor),
        ),
      ),
    );
  }
}


/// The computer's colors while the app follows its theme and it has sent them; null otherwise.
MfColors? computerColors(AppPrefs prefs) =>
    prefs.themeFromComputer && prefs.computerPalette.isNotEmpty ? MfColors.fromPalette(prefs.computerPalette) : null;
