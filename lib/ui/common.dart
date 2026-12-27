import 'dart:convert';

import 'package:material_ui/material_ui.dart';

import 'package:provider/provider.dart';

import '../state/app_prefs.dart';
import '../state/connection.dart';
import '../state/theme_settings.dart';
import '../theme/mf_colors.dart';
import '../theme/mf_icon.dart';
import '../theme/mf_theme.dart';
import '../theme/widgets.dart';
import 'file_page.dart';
import 'words.dart';

/// Asks before something hard to undo, as the desktop's question boxes do. True when the user agrees.
Future<bool> confirm(BuildContext context, String message, {String? title, String ok = 'OK', bool danger = false, bool hold = false}) async {
  final answer = await showDialog<bool>(
    context: context,
    builder: (context) {
      final c = context.mf;
      return AlertDialog(
        title: title == null ? null : Text(title, style: TextStyle(color: c.text, fontSize: 16, fontWeight: FontWeight.w700)),
        content: Text(message, style: TextStyle(color: c.text, fontSize: 14)),
        actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
        actions: [
          MfButton(label: Words.cancel, onPressed: () => Navigator.pop(context, false)),
          // What cannot be taken back is held down to confirm, so a stray tap does not do it.
          if (hold)
            MfHoldButton(key: const Key('holdConfirm'), label: ok, danger: danger, onConfirmed: () => Navigator.pop(context, true))
          else
            MfButton(label: ok, primary: !danger, danger: danger, onPressed: () => Navigator.pop(context, true)),
        ],
      );
    },
  );
  return answer ?? false;
}

/// What a list or pane shows with nothing in it yet: an icon, a title, a hint and any buttons (plugin/EmptyState.qml).
/// [busy] shows a moving bar instead of the icon while it loads.
class EmptyState extends StatelessWidget {
  const EmptyState({super.key, required this.icon, required this.title, this.detail, this.action, this.busy = false});

  final String icon;
  final String title;
  final String? detail;
  final Widget? action;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final c = context.mf;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(28),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 400),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            if (busy)
              SizedBox(width: 120, child: LinearProgressIndicator(minHeight: 4, borderRadius: BorderRadius.circular(2)))
            else
              MfIcon(icon, color: c.muted, size: 30),
            const SizedBox(height: 14),
            Text(title, textAlign: TextAlign.center, style: TextStyle(color: c.text, fontSize: 15, fontWeight: FontWeight.w600)),
            if (detail != null && detail!.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(detail!, textAlign: TextAlign.center, style: TextStyle(color: c.muted, fontSize: 12.5)),
            ],
            if (action != null) ...[const SizedBox(height: 16), action!],
          ]),
        ),
      ),
    );
  }
}

/// A row of buttons that wraps onto more lines when the screen is narrow (a Flow on the desktop). With Button labels
/// on Adaptive, its buttons keep their labels while they all fit on one line, and show icons only when they do not.
class ButtonRow extends StatelessWidget {
  const ButtonRow({super.key, required this.children, this.alignment = WrapAlignment.start});
  final List<Widget> children;
  final WrapAlignment alignment;
  static const spacing = 8.0;

  @override
  Widget build(BuildContext context) {
    final labels = MfButtonLabels.of(context);
    final row = Wrap(spacing: spacing, runSpacing: spacing, alignment: alignment, children: children);
    if (labels == null || labels.mode != ButtonLabels.adaptive) return row;
    return LayoutBuilder(builder: (context, constraints) {
      var width = -spacing;
      for (final child in children) {
        width += spacing + (child is MfButton ? child.labelledWidth(context) : 96);
      }
      return MfButtonLabels(mode: labels.mode, roomy: width <= constraints.maxWidth, child: row);
    });
  }
}

/// A tab's buttons laid out on the phone's width: the main button across the whole width, and the rest sharing the
/// line below in equal widths, three to a line at most (two and two for four), so the rows always line up.
class ActionGrid extends StatelessWidget {
  const ActionGrid({super.key, this.main, this.others = const []});
  final Widget? main;
  final List<Widget> others;
  static const spacing = 8.0;

  static List<int> rows(int count) => switch (count) {
        0 => const [],
        4 => const [2, 2],
        _ => [for (var left = count; left > 0; left -= 3) left >= 3 ? 3 : left],
      };

  @override
  Widget build(BuildContext context) {
    final lines = <Widget>[];
    if (main != null) lines.add(SizedBox(width: double.infinity, child: main));
    var at = 0;
    for (final count in rows(others.length)) {
      final row = others.sublist(at, at + count);
      at += count;
      lines.add(Row(children: [
        for (final (i, button) in row.indexed) ...[
          if (i > 0) const SizedBox(width: spacing),
          Expanded(child: SizedBox(width: double.infinity, child: button)),
        ],
      ]));
    }
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      for (final (i, line) in lines.indexed) ...[if (i > 0) const SizedBox(height: spacing), line],
    ]);
  }
}

/// The dim "detail" line under a title.
class Muted extends StatelessWidget {
  const Muted(this.text, {super.key, this.size = 12, this.maxLines});
  final String text;
  final double size;
  final int? maxLines;

  @override
  Widget build(BuildContext context) => Text(
        text,
        maxLines: maxLines,
        overflow: maxLines == null ? null : TextOverflow.ellipsis,
        style: TextStyle(color: context.mf.muted, fontSize: size),
      );
}

/// A tick box with its label, as InspectorCheck.
class CheckLabel extends StatelessWidget {
  const CheckLabel({super.key, required this.label, required this.value, required this.onChanged});
  final String label;
  final bool value;
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) => InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: onChanged == null ? null : () => onChanged!(!value),
        child: Padding(
          padding: const EdgeInsets.only(right: 8),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Checkbox(value: value, onChanged: onChanged == null ? null : (v) => onChanged!(v ?? false)),
            Text(label, style: TextStyle(color: context.mf.text, fontSize: 13)),
          ]),
        ),
      );
}

/// A menu opened under the widget [context] belongs to, as wide as it, as the computer switcher opens. A small
/// button's menu is [minWidth] wide instead, kept on the screen.
Future<T?> showMenuBelow<T>(BuildContext context, List<PopupMenuEntry<T>> items, {double minWidth = 0}) {
  final box = context.findRenderObject()! as RenderBox;
  final overlay = Overlay.of(context).context.findRenderObject()! as RenderBox;
  var topLeft = box.localToGlobal(box.paintBounds.bottomLeft + const Offset(0, 6), ancestor: overlay);
  final room = overlay.size.width - 32;
  final width = box.size.width >= minWidth ? box.size.width : (minWidth < room ? minWidth : room);
  if (topLeft.dx + width > overlay.size.width - 16) topLeft = Offset(overlay.size.width - 16 - width, topLeft.dy);
  return showMenu<T>(
    context: context,
    position: RelativeRect.fromLTRB(topLeft.dx, topLeft.dy, overlay.size.width - topLeft.dx - width, 0),
    constraints: BoxConstraints.tightFor(width: width),
    items: items,
  );
}

/// A choice shown on one line, as a field with a chevron, that opens its options under it: used instead of a row of
/// pills wherever the options can be many.
class DropdownField extends StatelessWidget {
  const DropdownField({super.key, required this.icon, required this.value, this.detail = '', required this.onTap, this.tip = ''});
  final String icon;
  final String value;
  final String detail;
  final String tip;

  /// Given the field's own context, so a menu can open under it with [showMenuBelow].
  final void Function(BuildContext fieldContext) onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.mf;
    return Builder(
      builder: (fieldContext) => Semantics(
        button: true,
        label: detail.isEmpty ? value : '$value, $detail',
        hint: tip,
        excludeSemantics: true,
        child: Material(
          color: c.field,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8), side: BorderSide(color: c.line)),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () => onTap(fieldContext),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 48),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 6, 12, 6),
                child: Row(children: [
                  MfIcon(icon, color: c.accent, size: 18),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                      Text(value, maxLines: 1, overflow: TextOverflow.ellipsis,
                          style: TextStyle(color: c.text, fontSize: 14, fontWeight: FontWeight.w600)),
                      if (detail.isNotEmpty) Muted(detail, size: 11.5, maxLines: 1),
                    ]),
                  ),
                  const SizedBox(width: 8),
                  MfChevron(color: c.muted, size: 14),
                ]),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A bar pinned under a list for what to do with the chosen rows, as photo and file apps show while items are
/// selected: each button an icon over a short label, sharing the width.
class SelectionBar extends StatelessWidget {
  const SelectionBar({super.key, required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final c = context.mf;
    return Container(
      decoration: BoxDecoration(color: c.panel, border: Border(top: BorderSide(color: c.border))),
      padding: const EdgeInsets.fromLTRB(8, 6, 8, 6),
      child: SafeArea(
        top: false,
        child: Row(children: [for (final child in children) Expanded(child: child)]),
      ),
    );
  }
}

/// One of a [SelectionBar]'s buttons; [primary] fills it with the accent.
class BarButton extends StatelessWidget {
  const BarButton({super.key, required this.label, required this.icon, this.onPressed, this.primary = false, this.menu = false});
  final String label;
  final String icon;
  final VoidCallback? onPressed;
  final bool primary;
  final bool menu;

  @override
  Widget build(BuildContext context) {
    final c = context.mf;
    final ink = primary ? c.accentText : c.text;
    return Semantics(
      button: true,
      enabled: onPressed != null,
      label: label,
      excludeSemantics: true,
      child: Opacity(
        opacity: onPressed == null ? 0.48 : 1,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 3),
          child: Material(
            color: primary ? c.accent : Colors.transparent,
            borderRadius: BorderRadius.circular(MfRadius.control),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: onPressed,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 7),
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  MfIcon(icon, color: ink, size: 20),
                  const SizedBox(height: 4),
                  Row(mainAxisSize: MainAxisSize.min, children: [
                    Flexible(child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis,
                        style: TextStyle(color: ink, fontSize: 12, fontWeight: FontWeight.w600))),
                    if (menu) ...[const SizedBox(width: 4), MfCaret(color: ink)],
                  ]),
                ]),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A show's or movie's poster from its public image address, at poster shape; a plain tile until it loads or when
/// there is none.
/// The poster large, over the page, until tapped.
Future<void> showPoster(BuildContext context, String url) => showDialog<void>(
      context: context,
      builder: (context) => GestureDetector(
        onTap: () => Navigator.pop(context),
        child: Dialog(
          key: const Key('posterView'),
          backgroundColor: Colors.transparent,
          insetPadding: const EdgeInsets.all(24),
          child: LayoutBuilder(builder: (context, room) {
            final width = room.maxWidth < room.maxHeight / 1.5 ? room.maxWidth : room.maxHeight / 1.5;
            return Center(child: InteractiveViewer(child: Poster(url: url, width: width)));
          }),
        ),
      ),
    );

class Poster extends StatelessWidget {
  const Poster({super.key, required this.url, this.width = 92});
  final String url;
  final double width;

  @override
  Widget build(BuildContext context) {
    final c = context.mf;
    final blank = Center(child: MfIcon('video', color: c.muted, size: width / 3.2));
    return Container(
      width: width,
      height: width * 1.5,
      decoration: BoxDecoration(color: c.sunken, borderRadius: BorderRadius.circular(width < 60 ? 5 : MfRadius.control), border: Border.all(color: c.border)),
      clipBehavior: Clip.antiAlias,
      child: url.isEmpty
          ? blank
          : url.startsWith('data:image/')
              ? Image.memory(base64Decode(url.substring(url.indexOf(',') + 1)), fit: BoxFit.cover, gaplessPlayback: true)
              : Image.network(url, fit: BoxFit.cover, gaplessPlayback: true, errorBuilder: (_, _, _) => blank),
    );
  }
}

/// Applies [ids] there, after asking, as Apply does on the desktop. When some would replace files already there,
/// MediaFlo 1.18.2 and later apply nothing and say which; this asks about those too, then applies them replacing
/// what is there. True when the files were sent to be applied.
Future<bool> applyFiles(BuildContext context, RemoteConnection connection, List<String> ids) async {
  final name = connection.state?.name ?? '';
  // Review mode: several files are looked at one by one on their own pages, and applied there, instead of together.
  if (ids.length > 1 && context.read<AppPrefs>().reviewMode) {
    for (final id in ids) {
      if (!context.mounted) return false;
      final went = await Navigator.of(context).push<bool>(MaterialPageRoute(
          builder: (_) => ChangeNotifierProvider.value(value: connection, child: FilePage(itemId: id))));
      if (went == null && !context.mounted) return false;
    }
    return true;
  }
  if (!await confirm(context, Words.applyAsk(ids.length, name), title: Words.applyTitle(name), ok: Words.apply, hold: ids.length > 1)) return false;
  connection.dismissNotice();
  final result = await connection.run('apply', {'items': ids});
  final ask = result.data['confirm'];
  if (result.ok || ask is! Map) {
    connection.tell(result.ok, result.message);
    return result.ok;
  }
  if (!context.mounted) return false;
  final files = [for (final file in (ask['files'] is List ? ask['files'] as List : const [])) if (file is String) file];
  final note = ask['note'] is String ? ask['note'] as String : '';
  final question = result.message.split('\n').first;
  final details = [...files.take(12), if (files.length > 12) Words.andMore(files.length - 12), if (note.isNotEmpty) '', if (note.isNotEmpty) note];
  final replace = await confirm(context, [question, '', ...details].join('\n'),
      title: ask['title'] is String ? ask['title'] as String : Words.replaceTitle, ok: Words.replace, danger: true, hold: true);
  if (!replace) {
    connection.tell(false, Words.nothingApplied);
    return false;
  }
  await connection.perform('apply', {'items': ids, 'replace': true});
  return true;
}
