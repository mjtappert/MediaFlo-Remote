import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../state/theme_settings.dart';
import '../theme/mf_colors.dart';
import '../theme/mf_icon.dart';
import '../theme/mf_theme.dart';

Future<void> showAppSettings(BuildContext context) => showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (_) => const AppSettingsSheet(),
    );

/// The app's own settings, as MediaFlo's Settings → General → Appearance: the theme, and how buttons are labelled.
class AppSettingsSheet extends StatelessWidget {
  const AppSettingsSheet({super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.mf;
    final settings = context.watch<ThemeSettings>();
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Semantics(header: true, child: Text('Appearance', style: TextStyle(color: c.text, fontSize: 17, fontWeight: FontWeight.w700))),
          const SizedBox(height: 14),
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
          const SizedBox(height: 6),
          Text('MediaFlo Remote controls MediaFlo 1.17.0 or later over Tailscale.', style: TextStyle(color: c.muted, fontSize: 12)),
        ]),
      ),
    );
  }
}

class _Heading extends StatelessWidget {
  const _Heading(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Text(text, style: TextStyle(color: context.mf.muted, fontSize: 12, fontWeight: FontWeight.w600)),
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
    return Column(children: [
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
                child: Row(children: [
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(label, style: TextStyle(color: c.text, fontSize: 14, fontWeight: FontWeight.w600)),
                      if (note.isNotEmpty) Text(note, style: TextStyle(color: c.muted, fontSize: 12)),
                    ]),
                  ),
                  if (value == choice) MfIcon('check', color: c.accent, size: 18),
                ]),
              ),
            ),
          ),
        ),
    ]);
  }
}
