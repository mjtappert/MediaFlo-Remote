import 'package:flutter/widgets.dart';
import 'package:flutter_svg/flutter_svg.dart';

import 'mf_icons_data.dart';
import 'plugin_symbols_data.dart';

String _hex(Color c) =>
    '#${(c.toARGB32() & 0xFFFFFF).toRadixString(16).padLeft(6, '0')}';

/// The largest plugin symbol drawn, as MediaFlo allows when it loads one.
const maxSymbolBytes = 16384;

/// Whether [name] is an icon the app can draw: one of MediaFlo's, or a known plugin's symbol.
bool knownIcon(String name) => mfIconDrawings.containsKey(name) || pluginSymbols.containsKey(name);

/// One of MediaFlo's line icons by name, drawn in [color]. A plugin's own symbol, named `plugin-<id>` as MediaFlo
/// names it, is drawn from [symbol] when the other computer sent it, else from the symbols the app carries.
class MfIcon extends StatelessWidget {
  const MfIcon(this.name, {super.key, required this.color, this.size = 18, this.symbol = ''});

  final String name;
  final Color color;
  final double size;

  /// A whole SVG document drawn in currentColor, as the plugin's symbol.svg.
  final String symbol;

  @override
  Widget build(BuildContext context) {
    final drawing = mfIconDrawings[name];
    final document = symbol.isNotEmpty && symbol.length <= maxSymbolBytes && symbol.contains('currentColor')
        ? symbol
        : pluginSymbols[name];
    if (drawing == null && document == null) return SizedBox(width: size, height: size);
    final svg = drawing == null
        ? document!.replaceAll('currentColor', _hex(color))
        : '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 16 16" fill="none" '
            'stroke="${_hex(color)}" stroke-width="1.5" stroke-linecap="round" stroke-linejoin="round">$drawing</svg>';
    return SizedBox(
      width: size,
      height: size,
      child: ExcludeSemantics(child: SvgPicture.string(svg, width: size, height: size)),
    );
  }
}
