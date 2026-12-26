import 'package:flutter/widgets.dart';
import 'package:flutter_svg/flutter_svg.dart';

/// MediaFlo Remote's icon: MediaFlo's blue-violet tile with its play button and tags, and the signal arcs of
/// MediaFlo's remote icon in the corner (assets/brand/mediaflo-remote.svg).
class MfLogo extends StatelessWidget {
  const MfLogo({super.key, this.size = 26});
  final double size;

  @override
  Widget build(BuildContext context) =>
      ExcludeSemantics(child: SvgPicture.asset('assets/brand/mediaflo-remote.svg', width: size, height: size));
}
