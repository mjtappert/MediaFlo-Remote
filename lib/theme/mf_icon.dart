import 'package:flutter/widgets.dart';
import 'package:flutter_svg/flutter_svg.dart';

import 'mf_icons_data.dart';

String _hex(Color c) =>
    '#${(c.toARGB32() & 0xFFFFFF).toRadixString(16).padLeft(6, '0')}';

/// One of MediaFlo's line icons by name, drawn in [color].
class MfIcon extends StatelessWidget {
  const MfIcon(this.name, {super.key, required this.color, this.size = 18});

  final String name;
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    final drawing = mfIconDrawings[name];
    if (drawing == null) return SizedBox(width: size, height: size);
    final svg = '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 16 16" fill="none" '
        'stroke="${_hex(color)}" stroke-width="1.5" stroke-linecap="round" stroke-linejoin="round">$drawing</svg>';
    return SizedBox(
      width: size,
      height: size,
      child: ExcludeSemantics(child: SvgPicture.string(svg, width: size, height: size)),
    );
  }
}
