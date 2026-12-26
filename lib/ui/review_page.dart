import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../api/models.dart';
import '../api/remote_api.dart';
import '../state/connection.dart';
import '../theme/mf_colors.dart';
import '../theme/widgets.dart';
import 'common.dart';
import 'words.dart';

/// Searches the selected files there, then shows the best result chosen for each, with the others to choose from,
/// before matching them, as the desktop's Match selected window does. Pops with true once matches are used.
class ReviewPage extends StatefulWidget {
  const ReviewPage({super.key, required this.items});
  final List<String> items;

  @override
  State<ReviewPage> createState() => _ReviewPageState();
}

class _ReviewPageState extends State<ReviewPage> {
  Map<String, dynamic>? _review;
  final Map<String, int> _chosen = {};

  /// The files whose result was chosen by hand, which later answers leave alone.
  final Set<String> _picked = {};
  String _problem = '';
  Timer? _poll;

  RemoteConnection get _connection => context.read<RemoteConnection>();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _start());
  }

  @override
  void dispose() {
    _poll?.cancel();
    super.dispose();
  }

  Future<void> _start() async {
    final result = await _connection.run('files_search', {'items': widget.items});
    if (!mounted) return;
    if (!result.ok) {
      setState(() => _problem = result.message);
      return;
    }
    _poll = Timer.periodic(const Duration(seconds: 1), (_) => _load());
    _load();
  }

  Future<void> _load() async {
    try {
      final result = await _connection.api.send('files_review');
      final review = result.data['review'];
      if (!mounted || review is! Map) return;
      setState(() {
        _review = Map<String, dynamic>.from(review);
        for (final row in _rows) {
          // The best result is chosen for each file once its results are in, until another is chosen by hand; a
          // file still being searched has none yet.
          final id = str(row['id']);
          final found = row['results'] is List && (row['results'] as List).isNotEmpty;
          if (!_picked.contains(id)) _chosen[id] = found ? whole((row['results'] as List).first is Map ? ((row['results'] as List).first as Map)['index'] : 0) : -1;
        }
      });
      if (!flag(_review!['running'])) _poll?.cancel();
    } on RemoteException catch (e) {
      if (mounted) setState(() => _problem = e.message);
    }
  }

  List<Map<String, dynamic>> get _rows =>
      _review?['items'] is List ? [for (final e in _review!['items'] as List) if (e is Map) Map<String, dynamic>.from(e)] : const [];

  bool get _running => _review == null || flag(_review!['running']);

  int get _count => _chosen.values.where((index) => index >= 0).length;

  Future<void> _use() async {
    final choices = [for (final MapEntry(:key, :value) in _chosen.entries) if (value >= 0) {'item': key, 'result': value}];
    final result = await _connection.perform('files_choose', {'choices': choices});
    if (mounted && result.ok) Navigator.pop(context, true);
  }

  String _label(Map<String, dynamic> result) => [
        str(result['title']),
        if (str(result['year']).isNotEmpty) str(result['year']),
        if (str(result['episode']).isNotEmpty) str(result['episode']),
        if (str(result['source']).isNotEmpty) str(result['source']),
        if (whole(result['score']) > 0) '${Words.score} ${whole(result['score'])}',
      ].join(' · ');

  @override
  Widget build(BuildContext context) {
    final c = context.mf;
    final review = _review;
    final done = review == null ? 0 : whole(review['done']);
    final total = review == null ? widget.items.length : whole(review['total']);
    return Scaffold(
      appBar: AppBar(title: const Text(Words.reviewTitle)),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Muted(Words.reviewHint),
            const SizedBox(height: 10),
            if (_problem.isNotEmpty) ...[MfBanner(level: 'orange', title: _problem), const SizedBox(height: 10)],
            if (_running && _problem.isEmpty) ...[
              LinearProgressIndicator(value: total > 0 && done > 0 ? done / total : null, minHeight: 4, borderRadius: BorderRadius.circular(2)),
              const SizedBox(height: 10),
            ],
            Expanded(
              child: MfListPanel(
                child: _rows.isEmpty
                    ? EmptyState(icon: 'wand', busy: _running && _problem.isEmpty, title: _running ? Words.searching : Words.reviewTitle)
                    : ListView(children: [
                        for (final row in _rows) _row(c, row),
                      ]),
              ),
            ),
            const SizedBox(height: 10),
            Row(children: [
              Expanded(child: Muted(_running ? Words.searching : Words.selected(_count))),
              MfButton(label: Words.cancel, onPressed: () => Navigator.pop(context, false)),
              const SizedBox(width: 8),
              MfButton(label: Words.useThese, primary: true, onPressed: !_running && _count > 0 ? _use : null),
            ]),
          ]),
        ),
      ),
    );
  }

  Widget _row(MfColors c, Map<String, dynamic> row) {
    final id = str(row['id']);
    final results = row['results'] is List ? [for (final e in row['results'] as List) if (e is Map) Map<String, dynamic>.from(e)] : const <Map<String, dynamic>>[];
    final chosen = _chosen[id] ?? -1;
    final current = chosen >= 0 ? results.where((r) => whole(r['index']) == chosen).firstOrNull : null;
    final now = flag(row['matched']) ? [if (str(row['source']).isNotEmpty) str(row['source']), '${Words.score} ${whole(row['score'])}'].join(' · ') : '';
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 8, 8, 10),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        // The poster of the result chosen, as Review matches shows on the desktop.
        Poster(url: current == null ? '' : str(current['poster']), width: 56),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text(str(row['name']), style: TextStyle(color: c.text, fontSize: 13, fontWeight: FontWeight.w600)),
            Muted(flag(row['running']) ? Words.searching : str(row['error']).isNotEmpty ? str(row['error']) : now, size: 11.5),
            const SizedBox(height: 6),
            if (results.isNotEmpty)
              DropdownField(
                icon: 'wand',
                value: current == null ? Words.skip : _label(current),
                detail: current == null ? '' : str(current['overview']),
                onTap: (field) async {
                  final picked = await showMenuBelow<int>(field, [
                    PopupMenuItem(value: -1, child: Text(Words.skip, style: TextStyle(color: c.text, fontSize: 14))),
                    for (final result in results)
                      PopupMenuItem(
                        value: whole(result['index']),
                        height: 64,
                        child: Row(children: [
                          Poster(url: str(result['poster']), width: 34),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                              Text(_label(result), style: TextStyle(color: c.text, fontSize: 13.5, fontWeight: FontWeight.w600)),
                              if (str(result['overview']).isNotEmpty) Muted(str(result['overview']), size: 11.5, maxLines: 1),
                            ]),
                          ),
                        ]),
                      ),
                  ], minWidth: 300);
                  if (picked != null) {
                    setState(() {
                      _chosen[id] = picked;
                      _picked.add(id);
                    });
                  }
                },
              ),
          ]),
        ),
      ]),
    );
  }
}
