import 'package:material_ui/material_ui.dart';

/// MediaFlo's colors, derived the same way the desktop app derives them (mediaflo/theme.py and mediaflo/quick.py):
/// a background, a foreground and an accent, with every other shade a fixed mix of those.
@immutable
class MfColors extends ThemeExtension<MfColors> {
  const MfColors({
    required this.dark,
    required this.window,
    required this.text,
    required this.accent,
    required this.accentText,
    required this.panel,
    required this.raised,
    required this.field,
    required this.border,
    required this.line,
    required this.hover,
    required this.muted,
    required this.selected,
    required this.sunken,
  });

  final bool dark;
  final Color window;
  final Color text;
  final Color accent;
  final Color accentText;
  final Color panel;
  final Color raised;
  final Color field;
  final Color border;
  final Color line;
  final Color hover;
  final Color muted;
  final Color selected;
  final Color sunken;

  // Status colors, the same in light and dark (LEVEL_COLORS in mediaflo/subtitle_cards.py).
  static const good = Color.fromARGB(255, 46, 160, 67);
  static const warning = Color.fromARGB(255, 226, 125, 30);
  static const bad = Color.fromARGB(255, 214, 69, 65);
  static const info = Color.fromARGB(255, 66, 133, 244);
  static const yellow = Color.fromARGB(255, 214, 170, 20);
  static const neutral = Color.fromARGB(255, 138, 143, 152);
  // Anything that leaves the computer; no status or accent uses it.
  static const remote = Color.fromARGB(255, 150, 88, 226);

  static Color mix(Color a, Color b, double amount) => Color.lerp(a, b, amount)!;

  factory MfColors.from({required Color background, required Color foreground, required Color accent}) {
    final dark = background.computeLuminance() < 0.18;
    return MfColors(
      dark: dark,
      window: background,
      text: foreground,
      accent: accent,
      accentText: accent.computeLuminance() > 0.179 ? Colors.black : Colors.white,
      panel: mix(background, foreground, 0.07),
      raised: mix(background, foreground, 0.11),
      field: mix(background, foreground, 0.12),
      border: mix(background, foreground, 0.2),
      line: mix(background, foreground, 0.17),
      hover: mix(background, foreground, 0.08),
      muted: mix(background, foreground, 0.62),
      selected: mix(background, accent, 0.22),
      sunken: mix(background, dark ? Colors.black : Colors.white, dark ? 0.22 : 0.55),
    );
  }

  /// The colors of MediaFlo's theme on a computer, from its {"background", "foreground", "accent"} as #rrggbb; null
  /// when any is missing or not a color.
  static MfColors? fromPalette(Map<String, String> palette) {
    Color? color(String key) {
      final hex = palette[key] ?? '';
      final value = RegExp(r'^#[0-9a-fA-F]{6}$').hasMatch(hex) ? int.tryParse(hex.substring(1), radix: 16) : null;
      return value == null ? null : Color(0xFF000000 | value);
    }

    final background = color('background'), foreground = color('foreground'), accent = color('accent');
    if (background == null || foreground == null || accent == null) return null;
    return MfColors.from(background: background, foreground: foreground, accent: accent);
  }

  /// MediaFlo's own Dark theme.
  static final darkTheme = MfColors.from(
      background: const Color(0xFF17191E), foreground: const Color(0xFFF0F2F5), accent: const Color(0xFF8CB4FF));

  /// MediaFlo's own Light theme.
  static final lightTheme = MfColors.from(
      background: const Color(0xFFF1F3F6), foreground: const Color(0xFF202631), accent: const Color(0xFF285DB4));

  /// A status color by name. Accepts both vocabularies MediaFlo uses: the plugin one (good, warning, bad, info,
  /// remote, muted) and the desktop one (ready, orange, red, rename, yellow).
  Color level(String? name) {
    switch (name) {
      case 'good':
      case 'ready':
        return good;
      case 'warning':
      case 'orange':
        return warning;
      case 'bad':
      case 'red':
        return bad;
      case 'info':
      case 'rename':
        return info;
      case 'yellow':
        return yellow;
      case 'remote':
        return remote;
      case 'accent':
        return accent;
      default:
        return neutral;
    }
  }

  @override
  MfColors copyWith({bool? dark}) => this;

  @override
  MfColors lerp(ThemeExtension<MfColors>? other, double t) {
    if (other is! MfColors) return this;
    Color l(Color a, Color b) => Color.lerp(a, b, t)!;
    return MfColors(
      dark: t < 0.5 ? dark : other.dark,
      window: l(window, other.window),
      text: l(text, other.text),
      accent: l(accent, other.accent),
      accentText: l(accentText, other.accentText),
      panel: l(panel, other.panel),
      raised: l(raised, other.raised),
      field: l(field, other.field),
      border: l(border, other.border),
      line: l(line, other.line),
      hover: l(hover, other.hover),
      muted: l(muted, other.muted),
      selected: l(selected, other.selected),
      sunken: l(sunken, other.sunken),
    );
  }
}

extension MfColorsContext on BuildContext {
  MfColors get mf => Theme.of(this).extension<MfColors>()!;
}
