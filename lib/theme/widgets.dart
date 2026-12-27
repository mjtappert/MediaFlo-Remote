import 'package:material_ui/material_ui.dart';

import '../state/theme_settings.dart';
import 'mf_colors.dart';
import 'mf_icon.dart';
import 'mf_theme.dart';

/// A panel with a title, an optional description, and the controls inside it (plugin/Card.qml).
class MfCard extends StatelessWidget {
  const MfCard({
    super.key,
    this.title,
    this.description,
    required this.child,
    this.padding = 15,
    this.onTap,
    this.selected = false,
  });

  final String? title;
  final String? description;
  final Widget child;
  final double padding;
  final VoidCallback? onTap;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final c = context.mf;
    final body = Padding(
      padding: EdgeInsets.all(padding),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (title != null)
            Semantics(
              header: true,
              child: Text(
                title!,
                style: TextStyle(color: c.text, fontSize: 15, fontWeight: FontWeight.w600),
              ),
            ),
          if (description != null)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(description!, style: TextStyle(color: c.muted, fontSize: 12)),
            ),
          if (title != null || description != null) const SizedBox(height: 11),
          child,
        ],
      ),
    );
    return Material(
      color: selected ? c.selected : c.panel,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(MfRadius.card),
        side: BorderSide(color: selected ? c.accent : c.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: onTap == null ? body : InkWell(onTap: onTap, child: body),
    );
  }
}

/// A card that folds to its title and a one-line summary, and opens to its content when tapped.
class MfFoldCard extends StatelessWidget {
  const MfFoldCard({
    super.key,
    required this.title,
    this.summary = '',
    required this.open,
    required this.onToggle,
    required this.child,
    this.trailing,
  });

  final String title;
  final String summary;
  final bool open;
  final VoidCallback onToggle;
  final Widget child;

  /// Something beside the title, such as a status dot.
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final c = context.mf;
    final header = Semantics(
      button: true,
      expanded: open,
      header: true,
      label: summary.isEmpty ? title : '$title, $summary',
      excludeSemantics: true,
      child: InkWell(
        onTap: onToggle,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(15, 13, 12, 13),
          child: Row(children: [
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(title, style: TextStyle(color: c.text, fontSize: 15, fontWeight: FontWeight.w600)),
                if (summary.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Text(summary, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: c.muted, fontSize: 12)),
                  ),
              ]),
            ),
            if (trailing != null) ...[trailing!, const SizedBox(width: 10)],
            AnimatedRotation(
              turns: open ? 0.5 : 0,
              duration: const Duration(milliseconds: 140),
              child: MfCaret(color: c.muted, size: 8),
            ),
          ]),
        ),
      ),
    );
    return Material(
      color: c.panel,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(MfRadius.card), side: BorderSide(color: c.border)),
      clipBehavior: Clip.antiAlias,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        header,
        AnimatedSize(
          duration: const Duration(milliseconds: 160),
          curve: Curves.easeOut,
          alignment: Alignment.topCenter,
          child: open
              ? Padding(padding: const EdgeInsets.fromLTRB(15, 0, 15, 15), child: child)
              : const SizedBox(width: double.infinity),
        ),
      ]),
    );
  }
}

/// The Button labels choice for the buttons below it, and whether there is room for their labels now. A button
/// row in Adaptive sets [roomy] from whether its buttons fit on one line with their labels.
class MfButtonLabels extends InheritedWidget {
  const MfButtonLabels({super.key, required this.mode, this.roomy = true, required super.child});

  final ButtonLabels mode;
  final bool roomy;

  static MfButtonLabels? of(BuildContext context) => context.dependOnInheritedWidgetOfExactType<MfButtonLabels>();

  @override
  bool updateShouldNotify(MfButtonLabels old) => old.mode != mode || old.roomy != roomy;
}

/// A button as MediaFlo draws them (plugin/ActionButton.qml). [primary] fills it with the accent, [danger] draws it
/// in the bad color. With an icon and no label it is a square icon button named by [tip].
class MfButton extends StatelessWidget {
  const MfButton({
    super.key,
    this.label,
    this.icon,
    this.tip,
    this.onPressed,
    this.primary = false,
    this.danger = false,
    this.opensMenu = false,
    this.compact = false,
    this.dense = false,
  });

  final String? label;
  final String? icon;
  final String? tip;
  final VoidCallback? onPressed;
  final bool primary;
  final bool danger;
  final bool opensMenu;

  /// A smaller button that sits in a list row beside a status pill.
  final bool compact;

  /// Less space at the sides, for buttons that share a line in equal widths (ActionGrid).
  final bool dense;

  static const _textStyle = TextStyle(fontSize: 14, fontWeight: FontWeight.w600);

  /// Its width with its label shown, to tell whether a row of buttons fits.
  double labelledWidth(BuildContext context) {
    if (label == null) return opensMenu ? 52 : 40;
    final painter = TextPainter(
      text: TextSpan(text: label, style: DefaultTextStyle.of(context).style.merge(_textStyle)),
      textDirection: TextDirection.ltr,
      textScaler: MediaQuery.textScalerOf(context),
    )..layout();
    final width = painter.width + (icon != null ? 24 : 0) + (opensMenu ? 13 : 0) + 28;
    return width < 72 ? 72 : width;
  }

  @override
  Widget build(BuildContext context) {
    final c = context.mf;
    final enabled = onPressed != null;
    final ink = primary
        ? c.accentText
        : danger
        ? MfColors.bad
        : c.text;
    final labels = MfButtonLabels.of(context);
    // Only buttons with both an icon and a label drop the label, as on the desktop.
    final labelHidden =
        label != null &&
        icon != null &&
        labels != null &&
        (labels.mode == ButtonLabels.icons || (labels.mode == ButtonLabels.adaptive && !labels.roomy));
    final shownLabel = labelHidden ? null : label;
    final iconOnly = shownLabel == null && icon != null;
    final tip = labelHidden ? label : this.tip;
    final child = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (icon != null) MfIcon(icon!, color: ink, size: compact ? 15 : 17),
        if (icon != null && shownLabel != null) SizedBox(width: dense ? 5 : 7),
        if (shownLabel != null)
          Flexible(
            child: Text(
              shownLabel,
              overflow: TextOverflow.ellipsis,
              style: _textStyle.copyWith(color: ink, fontSize: compact ? 12.5 : 14),
            ),
          ),
        if (opensMenu)
          Padding(
            padding: const EdgeInsets.only(left: 6),
            child: MfCaret(color: ink),
          ),
      ],
    );
    final button = Opacity(
      opacity: enabled ? 1 : 0.48,
      child: Material(
        color: primary ? c.accent : Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(MfRadius.control),
          side: primary ? BorderSide.none : BorderSide(color: danger ? MfColors.bad.withValues(alpha: 0.5) : c.border),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onPressed,
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minHeight: compact ? 32 : 40,
              minWidth: iconOnly ? (compact ? 32 : (opensMenu ? 52 : 40)) : (compact ? 0 : 72),
            ),
            child: Padding(
              padding: EdgeInsets.symmetric(
                horizontal: iconOnly ? (compact ? 6 : 8) : (compact ? 10 : (dense ? 8 : 14)),
                vertical: compact ? 5 : 8,
              ),
              child: Center(widthFactor: 1, heightFactor: 1, child: child),
            ),
          ),
        ),
      ),
    );
    return Semantics(
      button: true,
      enabled: enabled,
      label: label ?? tip,
      excludeSemantics: true,
      onTap: onPressed,
      child: tip != null ? Tooltip(message: tip, child: button) : button,
    );
  }
}

/// A small dot in a status color; [pulse] breathes it while work runs (plugin/StatusDot.qml).
class MfStatusDot extends StatefulWidget {
  const MfStatusDot({super.key, required this.level, this.pulse = false, this.size = 8});

  final String level;
  final bool pulse;
  final double size;

  @override
  State<MfStatusDot> createState() => _MfStatusDotState();
}

class _MfStatusDotState extends State<MfStatusDot> with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(vsync: this, duration: const Duration(milliseconds: 700));

  @override
  void initState() {
    super.initState();
    _sync();
  }

  @override
  void didUpdateWidget(MfStatusDot old) {
    super.didUpdateWidget(old);
    _sync();
  }

  void _sync() {
    if (widget.pulse) {
      if (!_controller.isAnimating) _controller.repeat(reverse: true);
    } else {
      _controller.stop();
      _controller.value = 0;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final color = context.mf.level(widget.level);
    return ExcludeSemantics(
      child: FadeTransition(
        opacity: Tween<double>(begin: 1, end: 0.35).animate(CurvedAnimation(parent: _controller, curve: Curves.easeInOutSine)),
        child: Container(
          width: widget.size,
          height: widget.size,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
      ),
    );
  }
}

/// A rounded pill with a dot and a word in a status color, such as "Set aside" in Automation activity.
class MfPill extends StatelessWidget {
  const MfPill(this.text, {super.key, required this.level, this.dot = true});

  final String text;
  final String level;
  final bool dot;

  @override
  Widget build(BuildContext context) {
    final tone = context.mf.level(level);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: tone.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: tone.withValues(alpha: 0.32)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (dot) ...[
            Container(
              width: 7,
              height: 7,
              decoration: BoxDecoration(color: tone, shape: BoxShape.circle),
            ),
            const SizedBox(width: 6),
          ],
          Flexible(
            child: Text(
              text,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(color: context.mf.text, fontSize: 12, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}

/// A message on a wash of its level's color with a bar down its left edge (InspectorBanner.qml).
class MfBanner extends StatelessWidget {
  const MfBanner({super.key, required this.level, required this.title, this.detail});

  final String level;
  final String title;
  final String? detail;

  @override
  Widget build(BuildContext context) {
    final c = context.mf;
    final tone = c.level(level);
    return Container(
      decoration: BoxDecoration(
        color: tone.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(9),
        border: Border.all(color: tone.withValues(alpha: 0.34)),
      ),
      clipBehavior: Clip.antiAlias,
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              width: 4,
              decoration: BoxDecoration(color: tone, borderRadius: BorderRadius.circular(2)),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 9, 10, 9),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      title,
                      style: TextStyle(color: c.text, fontSize: 13, fontWeight: FontWeight.w600),
                    ),
                    if (detail != null && detail!.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 3),
                        child: Text(detail!, style: TextStyle(color: c.muted, fontSize: 12)),
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A tab strip as MediaFlo's inspector draws it: names along a rule, the current one in the accent and underlined, with
/// an optional count pill after the name (plugin/TabStrip.qml).
class MfTabStrip extends StatelessWidget {
  const MfTabStrip({super.key, required this.tabs, required this.index, required this.onChanged, this.fill = false});

  final List<MfTab> tabs;

  /// Spread the tabs evenly across the strip; off, each is as wide as its name, centred together.
  final bool fill;
  final int index;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final c = context.mf;
    return Container(
      height: 50,
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: c.border)),
      ),
      // Each tab takes the strip's full height, so its underline sits on the rule, clear of the name and count.
      child: Row(
        mainAxisAlignment: fill ? MainAxisAlignment.start : MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < tabs.length; i++)
            _sized(
              Semantics(
                selected: i == index,
                button: true,
                label: tabs[i].count == null ? tabs[i].text : '${tabs[i].text}, ${tabs[i].count}',
                excludeSemantics: true,
                onTap: () => onChanged(i),
                child: InkWell(
                  onTap: () => onChanged(i),
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Flexible(
                              child: Text(
                                tabs[i].text,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: i == index ? c.accent : c.muted,
                                  fontSize: 14,
                                  fontWeight: i == index ? FontWeight.w600 : FontWeight.w400,
                                ),
                              ),
                            ),
                            if (tabs[i].count != null) ...[
                              const SizedBox(width: 5),
                              _CountPill(
                                count: tabs[i].count!,
                                tone: tabs[i].level == null ? (i == index ? c.accent : c.muted) : c.level(tabs[i].level),
                              ),
                            ],
                          ],
                        ),
                      ),
                      if (i == index)
                        Positioned(
                          bottom: -1,
                          left: 6,
                          right: 6,
                          child: Container(
                            height: 3,
                            decoration: BoxDecoration(color: c.accent, borderRadius: BorderRadius.circular(2)),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _sized(Widget child) => fill ? Expanded(child: child) : child;
}

class MfTab {
  const MfTab(this.text, {this.count, this.level});
  final String text;
  final int? count;
  final String? level;
}

class _CountPill extends StatelessWidget {
  const _CountPill({required this.count, required this.tone});
  final int count;
  final Color tone;

  @override
  Widget build(BuildContext context) => Container(
    constraints: const BoxConstraints(minWidth: 18),
    height: 18,
    padding: const EdgeInsets.symmetric(horizontal: 5),
    alignment: Alignment.center,
    decoration: BoxDecoration(color: tone.withValues(alpha: 0.18), borderRadius: BorderRadius.circular(9)),
    child: Text(
      '$count',
      style: TextStyle(color: tone, fontSize: 10, fontWeight: FontWeight.w700),
    ),
  );
}

/// An on/off switch as MediaFlo draws them: a 38 x 22 pill with a white knob (plugin/FormSwitch.qml).
class MfSwitch extends StatelessWidget {
  const MfSwitch({super.key, required this.value, required this.onChanged});

  final bool value;
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) {
    final c = context.mf;
    return Semantics(
      toggled: value,
      enabled: onChanged != null,
      onTap: onChanged == null ? null : () => onChanged!(!value),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onChanged == null ? null : () => onChanged!(!value),
        child: Opacity(
          opacity: onChanged == null ? 0.48 : 1,
          child: SizedBox(
            width: 48,
            height: 40,
            child: Center(
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 140),
                width: 38,
                height: 22,
                decoration: BoxDecoration(color: value ? c.accent : c.border, borderRadius: BorderRadius.circular(11)),
                child: AnimatedAlign(
                  duration: const Duration(milliseconds: 140),
                  curve: Curves.easeOutCubic,
                  alignment: value ? Alignment.centerRight : Alignment.centerLeft,
                  child: Container(
                    margin: const EdgeInsets.all(2),
                    width: 18,
                    height: 18,
                    decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A list on a sunken panel, as the main window's lists are drawn (ListPanel in RemoteSession.qml).
class MfListPanel extends StatelessWidget {
  const MfListPanel({super.key, required this.child, this.padding = const EdgeInsets.all(6)});
  final Widget child;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    final c = context.mf;
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: c.sunken,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: c.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: child,
    );
  }
}

/// The small ▾ after a button that opens a menu, drawn so it never depends on a font having the character.
class MfCaret extends StatelessWidget {
  const MfCaret({super.key, required this.color, this.size = 7});
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) => CustomPaint(size: Size(size, size * 0.6), painter: _CaretPainter(color));
}

class _CaretPainter extends CustomPainter {
  _CaretPainter(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawPath(
      Path()
        ..moveTo(0, 0)
        ..lineTo(size.width, 0)
        ..lineTo(size.width / 2, size.height)
        ..close(),
      Paint()..color = color,
    );
  }

  @override
  bool shouldRepaint(_CaretPainter old) => old.color != color;
}

/// The chevron at the end of a select field, as theme.py draws it: two strokes with round ends.
class MfChevron extends StatelessWidget {
  const MfChevron({super.key, required this.color, this.size = 12});
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) => CustomPaint(size: Size.square(size), painter: _ChevronPainter(color));
}

class _ChevronPainter extends CustomPainter {
  _ChevronPainter(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 24;
    canvas.drawPath(
      Path()
        ..moveTo(6 * s, 9 * s)
        ..lineTo(12 * s, 15 * s)
        ..lineTo(18 * s, 9 * s),
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.6 * s
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(_ChevronPainter old) => old.color != color;
}

/// A plugin's icon on a soft wash of its brand color, as on its button in the main window (PluginGlyph).
class MfPluginGlyph extends StatelessWidget {
  const MfPluginGlyph({super.key, required this.icon, required this.color, this.size = 26, this.symbol = ''});
  final String icon;
  final String symbol;

  /// `#rrggbb`, or empty for the accent.
  final String color;
  final double size;

  @override
  Widget build(BuildContext context) {
    final c = context.mf;
    final brand = color.length == 7 ? Color(int.parse('FF${color.substring(1)}', radix: 16)) : c.accent;
    final hsl = HSLColor.fromColor(brand);
    final ink = c.dark
        ? hsl.withLightness((hsl.lightness * 1.35).clamp(0.0, 0.92)).toColor()
        : hsl.withLightness((hsl.lightness / 1.15).clamp(0.0, 1.0)).toColor();
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: brand.withValues(alpha: c.dark ? 0.24 : 0.14),
        borderRadius: BorderRadius.circular(7 * size / 26),
        border: Border.all(color: brand.withValues(alpha: c.dark ? 0.5 : 0.35)),
      ),
      alignment: Alignment.center,
      child: MfIcon(
        icon.isNotEmpty && (knownIcon(icon) || symbol.isNotEmpty) ? icon : 'apps',
        symbol: symbol,
        color: ink,
        size: size * 0.62,
      ),
    );
  }
}

/// A whole-number setting with − and + buttons on either side of its value (InspectorNumber.qml). Tapping the value
/// types one in. [expand] lets the value take the width it is given, for steppers that share a line.
class MfStepper extends StatelessWidget {
  const MfStepper({
    super.key,
    required this.value,
    required this.minimum,
    required this.maximum,
    this.suffix = '',
    this.label = '',
    this.expand = false,
    this.onChanged,
  });
  final int value;
  final int minimum;
  final int maximum;
  final String suffix;

  /// What the number is, for the box that types one in and for screen readers.
  final String label;
  final bool expand;
  final ValueChanged<int>? onChanged;

  Future<void> _type(BuildContext context) async {
    final c = context.mf;
    final controller = TextEditingController(text: '$value');
    controller.selection = TextSelection(baseOffset: 0, extentOffset: controller.text.length);
    int? parse(String text) {
      return int.tryParse(text.trim())?.clamp(minimum, maximum);
    }

    final typed = await showDialog<int>(
      context: context,
      builder: (context) => AlertDialog(
        title: label.isEmpty ? null : Text(label, style: TextStyle(color: c.text, fontSize: 16, fontWeight: FontWeight.w700)),
        content: TextField(
          controller: controller,
          autofocus: true,
          keyboardType: TextInputType.number,
          decoration: InputDecoration(helperText: '$minimum–$maximum'),
          onSubmitted: (text) => Navigator.pop(context, parse(text)),
        ),
        actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
        actions: [
          MfButton(label: 'Cancel', onPressed: () => Navigator.pop(context)),
          MfButton(label: 'OK', primary: true, onPressed: () => Navigator.pop(context, parse(controller.text))),
        ],
      ),
    );
    controller.dispose();
    if (typed != null && typed != value) onChanged?.call(typed);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.mf;
    Widget step(bool more) {
      final next = value + (more ? 1 : -1);
      final usable = onChanged != null && next >= minimum && next <= maximum;
      final ink = usable ? c.text : c.muted;
      return Semantics(
        button: true,
        label: '${more ? 'More' : 'Less'}${label.isEmpty ? '' : ' $label'}',
        enabled: usable,
        excludeSemantics: true,
        child: Opacity(
          opacity: usable ? 1 : 0.45,
          child: Material(
            color: c.raised,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(MfRadius.control - 2), side: BorderSide(color: c.border)),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: usable ? () => onChanged!(next) : null,
              child: SizedBox(
                width: 38,
                height: 36,
                child: Stack(alignment: Alignment.center, children: [
                  Container(width: 13, height: 2, decoration: BoxDecoration(color: ink, borderRadius: BorderRadius.circular(1))),
                  if (more) Container(width: 2, height: 13, decoration: BoxDecoration(color: ink, borderRadius: BorderRadius.circular(1))),
                ]),
              ),
            ),
          ),
        ),
      );
    }

    final number = Semantics(
      button: onChanged != null,
      label: '${label.isEmpty ? '' : '$label '}$value',
      excludeSemantics: true,
      child: InkWell(
        borderRadius: BorderRadius.circular(6),
        onTap: onChanged == null ? null : () => _type(context),
        child: Container(
          height: 36,
          constraints: const BoxConstraints(minWidth: 44),
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(horizontal: 6),
          child: Text(
            '$value${suffix.isEmpty ? '' : ' $suffix'}',
            textAlign: TextAlign.center,
            style: TextStyle(color: c.text, fontSize: 15, fontWeight: FontWeight.w600, fontFeatures: const [FontFeature.tabularFigures()]),
          ),
        ),
      ),
    );

    return Opacity(
      opacity: onChanged == null ? 0.48 : 1,
      child: Container(
        height: 44,
        padding: const EdgeInsets.all(3),
        decoration: BoxDecoration(
          color: c.field,
          borderRadius: BorderRadius.circular(MfRadius.control),
          border: Border.all(color: c.border),
        ),
        child: Row(
          mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
          children: [step(false), if (expand) Expanded(child: number) else number, step(true)],
        ),
      ),
    );
  }
}

/// A row that scrolls sideways when it does not fit, fading out at an edge that has more beyond it, so it is plain
/// there is more to see.
class MfFadingRow extends StatefulWidget {
  const MfFadingRow({super.key, required this.children, this.spacing = 6});
  final List<Widget> children;
  final double spacing;

  @override
  State<MfFadingRow> createState() => _MfFadingRowState();
}

class _MfFadingRowState extends State<MfFadingRow> {
  final _controller = ScrollController();
  bool _before = false;
  bool _after = false;

  @override
  void initState() {
    super.initState();
    _controller.addListener(_update);
    WidgetsBinding.instance.addPostFrameCallback((_) => _update());
  }

  @override
  void didUpdateWidget(MfFadingRow old) {
    super.didUpdateWidget(old);
    WidgetsBinding.instance.addPostFrameCallback((_) => _update());
  }

  void _update() {
    if (!mounted || !_controller.hasClients) return;
    final p = _controller.position;
    final before = p.pixels > 1;
    final after = p.pixels < p.maxScrollExtent - 1;
    if (before != _before || after != _after) {
      setState(() {
        _before = before;
        _after = after;
      });
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const fade = 0.12;
    return ShaderMask(
      blendMode: BlendMode.dstIn,
      shaderCallback: (bounds) => LinearGradient(
        colors: [
          _before ? Colors.transparent : Colors.black,
          Colors.black,
          Colors.black,
          _after ? Colors.transparent : Colors.black,
        ],
        stops: const [0, fade, 1 - fade, 1],
      ).createShader(bounds),
      child: SingleChildScrollView(
        controller: _controller,
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            for (var i = 0; i < widget.children.length; i++) ...[if (i > 0) SizedBox(width: widget.spacing), widget.children[i]],
          ],
        ),
      ),
    );
  }
}

/// A chevron pointing right, after a row that opens a page.
class MfChevronRight extends StatelessWidget {
  const MfChevronRight({super.key, required this.color, this.size = 14});
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) => RotatedBox(quarterTurns: 3, child: MfChevron(color: color, size: size));
}


/// A button that acts only once held down for [duration], for what cannot be taken back, such as removing files or
/// replacing ones already there. It fills from the left while held and empties if let go early. A screen reader's
/// activate acts at once, since holding is hard there and the question was already read out.
class MfHoldButton extends StatefulWidget {
  const MfHoldButton({super.key, required this.label, required this.onConfirmed, this.danger = true,
      this.duration = const Duration(milliseconds: 900)});

  final String label;
  final VoidCallback onConfirmed;
  final bool danger;
  final Duration duration;

  @override
  State<MfHoldButton> createState() => _MfHoldButtonState();
}

class _MfHoldButtonState extends State<MfHoldButton> with SingleTickerProviderStateMixin {
  late final AnimationController _fill = AnimationController(vsync: this, duration: widget.duration)
    ..addStatusListener((status) {
      if (status == AnimationStatus.completed) widget.onConfirmed();
    });

  @override
  void dispose() {
    _fill.dispose();
    super.dispose();
  }

  void _release() {
    if (_fill.status != AnimationStatus.completed) _fill.reverse();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.mf;
    final tone = widget.danger ? c.level('red') : c.accent;
    return Semantics(
      button: true,
      label: 'Hold to ${widget.label}',
      onTap: widget.onConfirmed,
      excludeSemantics: true,
      child: Listener(
        onPointerDown: (_) => _fill.forward(),
        onPointerUp: (_) => _release(),
        onPointerCancel: (_) => _release(),
        child: AnimatedBuilder(
          animation: _fill,
          builder: (context, _) => Container(
            constraints: const BoxConstraints(minWidth: 120, minHeight: 40),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(MfRadius.control),
              border: Border.all(color: tone),
              gradient: LinearGradient(colors: [tone, tone, Colors.transparent, Colors.transparent],
                  stops: [0, _fill.value, _fill.value, 1]),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            child: Text(_fill.value > 0.5 ? widget.label : 'Hold to ${widget.label}',
                textAlign: TextAlign.center,
                style: TextStyle(color: _fill.value > 0.5 ? c.accentText : tone, fontSize: 14, fontWeight: FontWeight.w600)),
          ),
        ),
      ),
    );
  }
}
