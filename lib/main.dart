import 'package:flutter/material.dart';

import 'theme/mf_colors.dart';
import 'theme/mf_theme.dart';
import 'theme/widgets.dart';

void main() => runApp(const MediaFloRemoteApp());

class MediaFloRemoteApp extends StatelessWidget {
  const MediaFloRemoteApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'MediaFlo Remote',
      debugShowCheckedModeBanner: false,
      theme: buildMfTheme(MfColors.lightTheme),
      darkTheme: buildMfTheme(MfColors.darkTheme),
      themeMode: ThemeMode.system,
      home: const Scaffold(body: Center(child: MfButton(label: 'MediaFlo Remote', primary: true))),
    );
  }
}
