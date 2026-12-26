import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../state/theme_settings.dart';
import '../theme/mf_colors.dart';
import '../theme/mf_theme.dart';

Future<void> showAppSettings(BuildContext context) => showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (_) => const AppSettingsSheet(),
    );

/// The app's own settings. As in MediaFlo's Settings → General → Appearance, the theme follows the system or is fixed.
class AppSettingsSheet extends StatelessWidget {
  const AppSettingsSheet({super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.mf;
    final settings = context.watch<ThemeSettings>();
    const choices = [
      (ThemeMode.system, 'System', 'Follow this device\'s light or dark setting'),
      (ThemeMode.light, 'Light', ''),
      (ThemeMode.dark, 'Dark', ''),
    ];
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Semantics(header: true, child: Text('Appearance', style: TextStyle(color: c.text, fontSize: 17, fontWeight: FontWeight.w700))),
          const SizedBox(height: 12),
          for (final (mode, label, note) in choices)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Semantics(
                button: true,
                selected: settings.mode == mode,
                label: label,
                excludeSemantics: true,
                child: InkWell(
                  borderRadius: BorderRadius.circular(MfRadius.control),
                  onTap: () => settings.setMode(mode),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    decoration: BoxDecoration(
                      color: settings.mode == mode ? c.selected : Colors.transparent,
                      borderRadius: BorderRadius.circular(MfRadius.control),
                      border: Border.all(color: settings.mode == mode ? c.accent : c.border),
                    ),
                    child: Row(children: [
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(label, style: TextStyle(color: c.text, fontSize: 14, fontWeight: FontWeight.w600)),
                          if (note.isNotEmpty) Text(note, style: TextStyle(color: c.muted, fontSize: 12)),
                        ]),
                      ),
                      if (settings.mode == mode) Icon(Icons.check_rounded, color: c.accent, size: 20),
                    ]),
                  ),
                ),
              ),
            ),
          const SizedBox(height: 4),
          Text('MediaFlo Remote controls MediaFlo 1.17.0 or later over Tailscale.', style: TextStyle(color: c.muted, fontSize: 12)),
        ]),
      ),
    );
  }
}
