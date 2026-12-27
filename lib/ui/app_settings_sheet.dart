import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../data/computer_store.dart';
import '../state/app_prefs.dart';
import '../state/notifications.dart';
import '../state/theme_settings.dart';
import '../theme/mf_colors.dart';
import '../theme/mf_icon.dart';
import '../theme/mf_logo.dart';
import '../theme/mf_theme.dart';
import '../theme/widgets.dart';
import '../version.dart';
import 'common.dart';
import 'words.dart';

Future<void> showAppSettings(BuildContext context) =>
    Navigator.push(context, MaterialPageRoute<void>(builder: (_) => const AppSettingsPage()));

/// The app's own settings, laid out as MediaFlo's Settings cards: Appearance (the theme and how buttons are
/// labelled, as Settings → General → Appearance) and About.
class AppSettingsPage extends StatelessWidget {
  const AppSettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<ThemeSettings>();
    final prefs = context.watch<AppPrefs>();
    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
          children: [
            MfCard(
              title: 'Appearance',
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const _Heading('Theme'),
                  _Choices<ThemeMode>(
                    value: settings.mode,
                    onChanged: settings.setMode,
                    choices: const [
                      (ThemeMode.system, 'System', "Follow this device's light or dark setting"),
                      (ThemeMode.light, 'Light', ''),
                      (ThemeMode.dark, 'Dark', ''),
                    ],
                  ),
                  _SwitchRow(
                    key: const Key('themeFromComputer'),
                    title: "Follow the computer's theme",
                    detail: "Use MediaFlo's colors on the computer shown, light or dark and a theme's own, such as Omarchy's "
                        "(MediaFlo 1.19.1 or later). A computer's gear menu can keep its colors for every computer instead.",
                    value: prefs.themeFromComputer,
                    onChanged: prefs.setThemeFromComputer,
                  ),
                  if (prefs.themeFromComputer && prefs.colorsFrom.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: Text(
                          Words.colorsFrom(context.watch<ComputerStore>().computers
                              .where((computer) => computer.id == prefs.colorsFrom).map((computer) => computer.name).firstOrNull ?? '?'),
                          style: TextStyle(color: context.mf.muted, fontSize: 12)),
                    ),
                  const SizedBox(height: 10),
                  const _Heading('Button labels'),
                  _Choices<ButtonLabels>(
                    value: settings.buttonLabels,
                    onChanged: settings.setButtonLabels,
                    choices: const [
                      (ButtonLabels.labels, 'Icons and labels', 'Every button shows its icon and its name'),
                      (ButtonLabels.icons, 'Icons only', 'Buttons show just their icons; press and hold one for its name'),
                      (ButtonLabels.adaptive, 'Adaptive', 'Labels stay while a row of buttons fits on one line'),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            MfCard(
              title: 'Applying and notifications',
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                _SwitchRow(
                  key: const Key('notifications'),
                  title: 'Notifications',
                  detail: 'When a look applies files, a plugin is done, or files need a look there, from a check the app '
                      'runs in the background',
                  value: prefs.notifications,
                  onChanged: (on) {
                    prefs.setNotifications(on);
                    Notifications.shared.schedule(on);
                    if (on) Notifications.shared.ask();
                  },
                ),
                _SwitchRow(
                  key: const Key('reviewMode'),
                  title: 'Review each file before applying several',
                  detail: 'Applying several files opens each one in turn, to check it and apply it there',
                  value: prefs.reviewMode,
                  onChanged: prefs.setReviewMode,
                ),
              ]),
            ),
            const SizedBox(height: 14),
            const _About(),
          ],
        ),
      ),
    );
  }
}

/// Who made the app and under what licence, as the top card of MediaFlo's Settings → About.
class _About extends StatelessWidget {
  const _About();

  @override
  Widget build(BuildContext context) {
    final c = context.mf;
    final link = TextStyle(color: c.accent, fontSize: 12.5, decoration: TextDecoration.underline, decorationColor: c.accent);
    return MfCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const MfLogo(size: 56),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Semantics(
                      header: true,
                      child: Text(
                        'MediaFlo Remote $appVersion',
                        style: TextStyle(color: c.text, fontSize: 16, fontWeight: FontWeight.w700),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text.rich(
                      TextSpan(
                        style: TextStyle(color: c.muted, fontSize: 12.5),
                        children: [
                          const TextSpan(text: 'Free and open-source software under the '),
                          TextSpan(
                            text: 'MIT License',
                            style: link,
                            recognizer: _tap(() => _open('$projectUrl/blob/main/LICENSE')),
                          ),
                          const TextSpan(text: '.'),
                        ],
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Controls MediaFlo $minimumMediaFlo or later on your other computers, over Tailscale or your local network.',
                      style: TextStyle(color: c.muted, fontSize: 12.5),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          ButtonRow(
            children: [
              MfButton(label: 'Project page', icon: 'export', onPressed: () => _open(projectUrl)),
              MfButton(
                label: 'Open-source licenses',
                icon: 'file',
                onPressed: () => showLicensePage(
                  context: context,
                  applicationName: 'MediaFlo Remote',
                  applicationVersion: appVersion,
                  applicationIcon: const Padding(padding: EdgeInsets.all(12), child: MfLogo(size: 48)),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  static TapGestureRecognizer _tap(VoidCallback onTap) => TapGestureRecognizer()..onTap = onTap;

  static Future<void> _open(String url) => launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
}

class _Heading extends StatelessWidget {
  const _Heading(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Text(
      text,
      style: TextStyle(color: context.mf.muted, fontSize: 12, fontWeight: FontWeight.w600),
    ),
  );
}

class _Choices<T> extends StatelessWidget {
  const _Choices({required this.value, required this.onChanged, required this.choices});
  final T value;
  final ValueChanged<T> onChanged;
  final List<(T, String, String)> choices;

  @override
  Widget build(BuildContext context) {
    final c = context.mf;
    return Column(
      children: [
        for (final (choice, label, note) in choices)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Semantics(
              button: true,
              selected: value == choice,
              label: label,
              excludeSemantics: true,
              child: InkWell(
                borderRadius: BorderRadius.circular(MfRadius.control),
                onTap: () => onChanged(choice),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                  decoration: BoxDecoration(
                    color: value == choice ? c.selected : Colors.transparent,
                    borderRadius: BorderRadius.circular(MfRadius.control),
                    border: Border.all(color: value == choice ? c.accent : c.border),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              label,
                              style: TextStyle(color: c.text, fontSize: 14, fontWeight: FontWeight.w600),
                            ),
                            if (note.isNotEmpty) Text(note, style: TextStyle(color: c.muted, fontSize: 12)),
                          ],
                        ),
                      ),
                      if (value == choice) MfIcon('check', color: c.accent, size: 18),
                    ],
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}


/// A setting turned on or off: its name, a line about it, and the switch, as MediaFlo's Settings rows.
class _SwitchRow extends StatelessWidget {
  const _SwitchRow({super.key, required this.title, required this.detail, required this.value, required this.onChanged});
  final String title;
  final String detail;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final c = context.mf;
    return MergeSemantics(
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: () => onChanged(!value),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Row(children: [
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(title, style: TextStyle(color: c.text, fontSize: 14, fontWeight: FontWeight.w500)),
                const SizedBox(height: 2),
                Text(detail, style: TextStyle(color: c.muted, fontSize: 12)),
              ]),
            ),
            const SizedBox(width: 12),
            MfSwitch(value: value, onChanged: onChanged),
          ]),
        ),
      ),
    );
  }
}
