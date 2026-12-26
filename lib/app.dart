import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'data/computer.dart';
import 'data/computer_store.dart';
import 'state/connection.dart';
import 'state/theme_settings.dart';
import 'theme/mf_colors.dart';
import 'theme/mf_theme.dart';
import 'theme/widgets.dart';
import 'ui/home_page.dart';

/// The app, given its stores so tests can supply their own.
class MediaFloRemoteApp extends StatelessWidget {
  const MediaFloRemoteApp({super.key, required this.computers, required this.themeSettings, this.connectionFor, this.fontFallback});

  final ComputerStore computers;
  final ThemeSettings themeSettings;
  final RemoteConnection Function(Computer computer)? connectionFor;

  /// Fonts for characters the platform font lacks; the screenshot renderer passes one.
  final List<String>? fontFallback;

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: computers),
        ChangeNotifierProvider.value(value: themeSettings),
      ],
      child: Consumer<ThemeSettings>(
        builder: (context, settings, _) => MaterialApp(
          title: 'MediaFlo Remote',
          debugShowCheckedModeBanner: false,
          theme: buildMfTheme(MfColors.lightTheme, fontFallback: fontFallback),
          darkTheme: buildMfTheme(MfColors.darkTheme, fontFallback: fontFallback),
          themeMode: settings.mode,
          builder: (context, child) => MfButtonLabels(mode: settings.buttonLabels, child: child!),
          home: HomePage(connectionFor: connectionFor),
        ),
      ),
    );
  }
}
