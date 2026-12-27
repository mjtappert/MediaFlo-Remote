import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../api/models.dart';
import '../api/remote_api.dart';
import '../state/connection.dart';
import '../theme/mf_colors.dart';
import '../theme/mf_icon.dart';
import '../theme/mf_theme.dart';
import '../theme/widgets.dart';
import 'common.dart';
import 'words.dart';

/// Renames the selected files there from one pattern with a counter, as the desktop's Batch rename does (MediaFlo
/// 1.18.0 and later): the files are numbered in the order shown, and every new name is previewed by that computer
/// before anything is renamed. It renames in the write queue there, recorded for Undo. Pops with true once renamed.
class RenamePage extends StatefulWidget {
  const RenamePage({super.key, required this.items, required this.names});
  final List<String> items;

  /// Each file's name now, by its id, to show before the first preview arrives.
  final Map<String, String> names;

  @override
  State<RenamePage> createState() => RenamePageState();
}

class RenamePageState extends State<RenamePage> {
  late List<String> _order = List.of(widget.items);
  final TextEditingController _pattern = TextEditingController();
  Map<String, dynamic>? _preview;
  bool _suggested = false;
  int _start = 1;
  int _digits = 2;
  int _step = 1;
  bool _share = true;
  int _current = -1;
  Timer? _debounce;
  int _asked = 0;

  RemoteConnection get _connection => context.read<RemoteConnection>();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _ask());
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _pattern.dispose();
    super.dispose();
  }

  void _later() {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 300), _ask);
  }

  /// Asks that computer what the pattern names each file; only the latest answer is shown.
  Future<void> _ask() async {
    final serial = ++_asked;
    try {
      final result = await _connection.api.send('batch_rename_preview', {
        'items': _order,
        'pattern': _pattern.text,
        'step': _step,
        'share': _share,
      });
      final preview = result.data['preview'];
      if (!mounted || serial != _asked) return;
      if (preview is! Map) {
        setState(() => _preview = {'ready': false, 'problem': result.message.isEmpty ? Words.needsNewer : result.message, 'rows': []});
        return;
      }
      final shown = Map<String, dynamic>.from(preview);
      final suggestion = shown['suggestion'] is Map ? Map<String, dynamic>.from(shown['suggestion'] as Map) : const <String, dynamic>{};
      // It starts from the show's name the files give, as Batch rename does there.
      if (!_suggested && _pattern.text.isEmpty && str(suggestion['pattern']).isNotEmpty) {
        _suggested = true;
        _pattern.text = str(suggestion['pattern']);
        _start = whole(suggestion['start']) > 0 ? whole(suggestion['start']) : 1;
        _ask();
        return;
      }
      _suggested = true;
      setState(() => _preview = shown);
    } on RemoteException catch (e) {
      if (mounted && serial == _asked) setState(() => _preview = {'ready': false, 'problem': e.message, 'rows': []});
    }
  }

  void _insert(String text) {
    final value = _pattern.value;
    final selection = value.selection.isValid ? value.selection : TextSelection.collapsed(offset: value.text.length);
    final next = value.text.replaceRange(selection.start, selection.end, text);
    _pattern.value = TextEditingValue(text: next, selection: TextSelection.collapsed(offset: selection.start + text.length));
    _later();
    setState(() {});
  }

  List<Map<String, dynamic>> get _rows {
    final rows = {
      for (final row in (_preview?['rows'] is List ? _preview!['rows'] as List : const []))
        if (row is Map) str(row['id']): Map<String, dynamic>.from(row),
    };
    return [
      for (final id in _order) rows[id] ?? {'id': id, 'original': widget.names[id] ?? id, 'target': '', 'subtitles': const []},
    ];
  }

  bool get _ready => flag(_preview?['ready']);

  /// Names in the order a person reads them, as MediaFlo sorts them: numbers by value, the rest ignoring case.
  static int natural(String a, String b) {
    List<Object> key(String text) => [
          for (final part in RegExp(r'\d+|\D+').allMatches(text)) int.tryParse(part.group(0)!) ?? part.group(0)!.toLowerCase(),
        ];
    final ka = key(a), kb = key(b);
    for (var i = 0; i < ka.length && i < kb.length; i++) {
      final x = ka[i], y = kb[i];
      final c = x is int && y is int ? x.compareTo(y) : x is int ? 1 : y is int ? -1 : (x as String).compareTo(y as String);
      if (c != 0) return c;
    }
    return ka.length.compareTo(kb.length);
  }

  Future<void> _sort(BuildContext field) async {
    final c = context.mf;
    const sorts = [
      ('original_asc', 'Original name: A–Z'),
      ('original_desc', 'Original name: Z–A'),
      ('new_asc', 'New name: A–Z'),
      ('new_desc', 'New name: Z–A'),
      ('queue', 'Original queue order'),
    ];
    final choice = await showMenuBelow<String>(field, [
      for (final (value, label) in sorts) PopupMenuItem(value: value, child: Text(label, style: TextStyle(color: c.text, fontSize: 14))),
    ]);
    if (choice == null || !mounted) return;
    if (choice == 'queue') {
      setState(() => _order = List.of(widget.items));
    } else {
      final column = choice.startsWith('original') ? 'original' : 'target';
      if (column == 'target' && !_ready) return;
      final rows = {for (final row in _rows) str(row['id']): str(row[column])};
      setState(() {
        _order.sort((a, b) => natural(rows[a]!, rows[b]!) * (choice.endsWith('desc') ? -1 : 1));
        _current = -1;
      });
    }
    _ask();
  }

  void _move(int direction) {
    if (_current < 0 || _current + direction < 0 || _current + direction >= _order.length) return;
    setState(() {
      _order.insert(_current + direction, _order.removeAt(_current));
      _current += direction;
    });
    _ask();
  }

  Future<void> _rename() async {
    final name = _connection.state?.name ?? '';
    final count = _order.length;
    final ask = count == 1
        ? 'Rename 1 selected file on $name, and the subtitles shown? Tags are not changed. Undo is there too.'
        : 'Rename $count selected files on $name, and the subtitles shown? Tags are not changed. Undo is there too.';
    if (!await confirm(context, ask, title: Words.renameFiles, ok: Words.renameFiles, hold: count > 1)) return;
    final result = await _connection.perform('batch_rename', {'items': _order, 'pattern': _pattern.text, 'step': _step, 'share': _share});
    if (mounted && result.ok) Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.mf;
    final problem = str(_preview?['problem']);
    return Scaffold(
      appBar: AppBar(title: const Text(Words.renameTitle)),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Expanded(
              child: ListView(children: [
                Muted(Words.renameSummary),
                const SizedBox(height: 12),
                Text(Words.pattern, style: TextStyle(color: c.muted, fontSize: 12, fontWeight: FontWeight.w600)),
                const SizedBox(height: 5),
                TextField(
                  controller: _pattern,
                  autocorrect: false,
                  enableSuggestions: false,
                  onChanged: (_) {
                    _later();
                    setState(() {});
                  },
                ),
                const SizedBox(height: 10),
                ButtonRow(children: [
                  MfButton(label: Words.insertCounter, icon: 'add', onPressed: () => _insert('<Inc Nr:${'$_start'.padLeft(_digits, '0')}>')),
                  MfButton(label: Words.insertOriginal, icon: 'file', onPressed: () => _insert('<Original>')),
                ]),
                const SizedBox(height: 12),
                Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Expanded(child: _number(c, Words.start, _start, 0, 99999, (v) => setState(() => _start = v))),
                  const SizedBox(width: 8),
                  Expanded(child: _number(c, Words.digits, _digits, 1, 6, (v) => setState(() => _digits = v))),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _number(c, Words.step, _step, 1, 1000, (v) {
                      setState(() => _step = v);
                      _later();
                    }),
                  ),
                ]),
                const SizedBox(height: 10),
                Row(children: [
                  Expanded(child: Text(Words.shareNumbers, style: TextStyle(color: c.text, fontSize: 13))),
                  MfSwitch(
                    value: _share,
                    onChanged: (v) {
                      setState(() => _share = v);
                      _ask();
                    },
                  ),
                ]),
                if (problem.isNotEmpty) ...[const SizedBox(height: 10), MfBanner(level: 'orange', title: problem)],
                const SizedBox(height: 12),
                Row(children: [
                  Expanded(child: DropdownField(icon: 'sort', value: Words.sortFiles, onTap: _sort)),
                  const SizedBox(width: 8),
                  MfButton(icon: 'up', tip: Words.moveUp, onPressed: _current > 0 ? () => _move(-1) : null),
                  const SizedBox(width: 6),
                  MfButton(icon: 'down', tip: Words.moveDown, onPressed: _current >= 0 && _current < _order.length - 1 ? () => _move(1) : null),
                ]),
                const SizedBox(height: 10),
                MfListPanel(
                  child: Column(children: [
                    for (final (index, row) in _rows.indexed) _row(c, index, row),
                  ]),
                ),
              ]),
            ),
            const SizedBox(height: 10),
            Row(children: [
              Expanded(child: Muted(_ready ? Words.selected(_order.length) : '')),
              MfButton(label: Words.cancel, onPressed: () => Navigator.pop(context, false)),
              const SizedBox(width: 8),
              MfButton(label: Words.renameFiles, icon: 'rename', primary: true, onPressed: _ready ? _rename : null),
            ]),
          ]),
        ),
      ),
    );
  }

  Widget _number(MfColors c, String label, int value, int minimum, int maximum, ValueChanged<int> changed) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(label, style: TextStyle(color: c.muted, fontSize: 12, fontWeight: FontWeight.w600)),
          const SizedBox(height: 5),
          MfStepper(value: value, minimum: minimum, maximum: maximum, label: label, expand: true, onChanged: changed),
        ],
      );

  Widget _row(MfColors c, int index, Map<String, dynamic> row) {
    final subtitles = row['subtitles'] is List
        ? [for (final e in row['subtitles'] as List) if (e is Map) '${str(e['from'])} → ${str(e['to'])}']
        : const <String>[];
    return Material(
      color: index == _current ? c.selected : Colors.transparent,
      borderRadius: BorderRadius.circular(MfRadius.control),
      child: InkWell(
        borderRadius: BorderRadius.circular(MfRadius.control),
        onTap: () => setState(() => _current = index == _current ? -1 : index),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            SizedBox(width: 26, child: Muted('${index + 1}')),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(str(row['target']).isEmpty ? '—' : str(row['target']),
                    style: TextStyle(color: c.text, fontSize: 13, fontWeight: FontWeight.w600)),
                Muted(str(row['original']), size: 11.5),
                for (final line in subtitles) Muted(line, size: 11),
              ]),
            ),
            if (index == _current) Padding(padding: const EdgeInsets.only(top: 2), child: MfIcon('sort', color: c.accent, size: 16)),
          ]),
        ),
      ),
    );
  }
}
