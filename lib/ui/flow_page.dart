import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../api/models.dart';
import '../api/remote_api.dart';
import '../state/connection.dart';
import '../theme/mf_colors.dart';
import '../theme/mf_icon.dart';
import '../theme/mf_logo.dart';
import '../theme/mf_theme.dart';
import '../theme/widgets.dart';
import 'common.dart';
import '../state/app_prefs.dart';
import 'words.dart';

/// AutomationFlo on a phone (MediaFlo 1.18.4 and later): how files move into, through, and out of MediaFlo on that
/// computer. The desktop's five lanes run down the screen here, each tile with where it sends files; tapping a tile
/// opens its card, with what it does, its folders, and where it is set up.
class FlowPage extends StatefulWidget {
  const FlowPage({super.key});

  @override
  State<FlowPage> createState() => _FlowPageState();
}

class _FlowPageState extends State<FlowPage> {
  Map<String, dynamic>? _flow;
  String _problem = '';
  Timer? _timer;

  RemoteConnection get _connection => context.read<RemoteConnection>();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
    // Asked again now and then, so work in progress and new problems show.
    _timer = Timer.periodic(const Duration(seconds: 4), (_) => _load());
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final result = await _connection.api.send('flow');
      if (!mounted) return;
      final raw = result.data['flow'];
      setState(() {
        if (raw is Map) {
          _flow = Map<String, dynamic>.from(raw);
          _problem = '';
        } else {
          _problem = result.message.isNotEmpty ? result.message : Words.flowNeedsNewer;
        }
      });
    } on RemoteException catch (e) {
      if (mounted) setState(() => _problem = e.message);
    }
  }

  List<Map<String, dynamic>> _list(Object? value) => value is List ? [for (final e in value) if (e is Map) Map<String, dynamic>.from(e)] : const [];

  @override
  Widget build(BuildContext context) {
    final c = context.mf;
    final flow = _flow;
    final prefs = context.watch<AppPrefs>();
    return Scaffold(
      appBar: AppBar(title: const Text('AutomationFlo'), actions: [
        IconButton(
          key: const Key('flowSimplify'),
          tooltip: prefs.flowSimplify ? Words.flowShowAll : Words.flowSimplifyTip,
          isSelected: prefs.flowSimplify,
          icon: Icon(prefs.flowSimplify ? Icons.filter_alt : Icons.filter_alt_outlined, color: prefs.flowSimplify ? c.accent : c.text),
          onPressed: () => prefs.setFlowSimplify(!prefs.flowSimplify),
        ),
        IconButton(
          key: const Key('flowHelp'),
          tooltip: Words.flowHelpTitle,
          icon: Icon(Icons.help_outline, color: c.text),
          onPressed: () => prefs.setFlowHelpSeen(!prefs.flowHelpSeen),
        ),
      ]),
      body: SafeArea(
        child: flow == null
            ? EmptyState(icon: 'flow', busy: _problem.isEmpty, title: _problem.isEmpty ? Words.loading : _problem)
            : RefreshIndicator(onRefresh: _load, child: _lanes(c, flow)),
      ),
    );
  }

  Widget _lanes(MfColors c, Map<String, dynamic> flow) {
    final prefs = context.watch<AppPrefs>();
    var nodes = _list(flow['nodes']);
    var edges = _list(flow['edges']);
    var hidden = 0;
    if (prefs.flowSimplify) {
      // As MediaFlo's Simplify: what is turned off, and tiles left with no arrows but MediaFlo, are left out.
      edges = [for (final edge in edges) if (!flag(edge['off'])) edge];
      final linked = {for (final edge in edges) ...[str(edge['from']), str(edge['to'])], 'mediaflo'};
      final kept = [for (final node in nodes) if (!flag(node['off']) && linked.contains(str(node['id']))) node];
      hidden = nodes.length - kept.length;
      nodes = kept;
      final ids = {for (final node in nodes) str(node['id'])};
      edges = [for (final edge in edges) if (ids.contains(str(edge['from'])) && ids.contains(str(edge['to']))) edge];
    }
    final lanes = flow['lanes'] is List ? [for (final lane in flow['lanes'] as List) '$lane'] : const <String>[];
    final byId = {for (final node in nodes) str(node['id']): node};
    final problems = whole(flow['problems']);
    final children = <Widget>[
      MfBanner(level: problems > 0 ? 'orange' : 'ready', title: str(flow['summary']), detail: Words.flowHint),
      const SizedBox(height: 14),
      if (!prefs.flowHelpSeen) ...[
        Container(
          key: const Key('flowHelpCard'),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: c.accent.withValues(alpha: 0.10),
            borderRadius: BorderRadius.circular(MfRadius.card),
            border: Border.all(color: c.accent.withValues(alpha: 0.35)),
          ),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(Words.flowHelpTitle, style: TextStyle(color: c.text, fontSize: 14, fontWeight: FontWeight.w600)),
            const SizedBox(height: 4),
            const Muted(Words.flowHelpText),
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(key: const Key('flowGotIt'), onPressed: () => prefs.setFlowHelpSeen(true), child: const Text(Words.flowGotIt)),
            ),
          ]),
        ),
        const SizedBox(height: 14),
      ],
      if (flag(flow['empty'])) ...[
        MfBanner(level: 'muted', title: Words.flowEmptyTitle, detail: Words.flowEmptyText),
        const SizedBox(height: 14),
      ],
      if (hidden > 0) ...[
        Center(child: Muted(Words.flowHidden(hidden), size: 11.5)),
        const SizedBox(height: 10),
      ],
    ];
    final leading = children.length;
    for (var lane = 0; lane < lanes.length; lane++) {
      final members = [for (final node in nodes) if (whole(node['lane']) == lane) node];
      if (members.isEmpty) continue;
      if (children.length > leading) {
        children.add(Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Center(child: MfIcon('down', color: c.muted, size: 18)),
        ));
      }
      children.add(Padding(
        padding: const EdgeInsets.only(bottom: 8, left: 2),
        child: Text(lanes[lane].toUpperCase(),
            style: TextStyle(color: c.muted, fontSize: 11, fontWeight: FontWeight.w600, letterSpacing: 1.2)),
      ));
      for (final node in members) {
        final out = [for (final edge in edges) if (str(edge['from']) == str(node['id'])) edge];
        children.add(Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: _Tile(node: node, out: out, nodes: byId, onTap: () => _card(node, out, byId)),
        ));
      }
    }
    return ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 28), physics: const AlwaysScrollableScrollPhysics(), children: children);
  }

  void _card(Map<String, dynamic> node, List<Map<String, dynamic>> out, Map<String, Map<String, dynamic>> byId) {
    final c = context.mf;
    final folders = _list(node['folders']);
    final actions = _list(node['actions']);
    final problem = str(node['problem']);
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: c.window,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 0, 18, 18),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Row(children: [
              _Glyph(node: node, size: 36),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(str(node['title']), style: TextStyle(color: c.text, fontSize: 17, fontWeight: FontWeight.w700)),
                  if (str(node['detail']).isNotEmpty) Muted(str(node['detail'])),
                ]),
              ),
            ]),
            if (problem.isNotEmpty) ...[const SizedBox(height: 12), MfBanner(level: 'orange', title: problem)],
            if (str(node['card']).isNotEmpty) ...[
              const SizedBox(height: 12),
              Text(str(node['card']), style: TextStyle(color: c.text, fontSize: 13, height: 1.35)),
            ],
            if (folders.isNotEmpty) ...[
              const SizedBox(height: 12),
              MfListPanel(
                child: Column(children: [
                  for (final folder in folders)
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                      child: Row(children: [
                        MfIcon('folder', color: flag(folder['exists']) ? c.muted : MfColors.warning, size: 16),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text(str(folder['shown']).isNotEmpty ? str(folder['shown']) : str(folder['path']),
                                style: TextStyle(color: c.text, fontSize: 13), maxLines: 2, overflow: TextOverflow.ellipsis),
                            Muted(flag(folder['exists']) ? str(folder['note']) : Words.flowMissing, size: 11.5),
                          ]),
                        ),
                      ]),
                    ),
                ]),
              ),
            ],
            if (out.isNotEmpty) ...[
              const SizedBox(height: 12),
              for (final edge in out) _EdgeLine(edge: edge, to: byId[str(edge['to'])]),
            ],
            // Where it is set up: on that computer, where MediaFlo's Settings and plugins are.
            for (final action in actions)
              Padding(
                padding: const EdgeInsets.only(top: 10),
                child: Row(children: [
                  MfIcon(str(action['kind']) == 'settings' ? 'settings' : 'apps', color: c.muted, size: 15),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Muted(str(action['kind']) == 'settings'
                        ? Words.flowSetUpIn(str(action['page']))
                        : Words.flowSetUpInPlugin(str(action['label']))),
                  ),
                ]),
              ),
          ]),
        ),
      ),
    );
  }
}

/// A tile: what it is, what it is doing, and where it sends files.
class _Tile extends StatelessWidget {
  const _Tile({required this.node, required this.out, required this.nodes, required this.onTap});
  final Map<String, dynamic> node;
  final List<Map<String, dynamic>> out;
  final Map<String, Map<String, dynamic>> nodes;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.mf;
    final hub = str(node['kind']) == 'mediaflo';
    final problem = str(node['problem']);
    // A dot only when something is other than fine: needs a look, working now, or turned off.
    final level = problem.isNotEmpty ? 'orange' : flag(node['busy']) ? 'accent' : flag(node['off']) ? 'muted' : '';
    // Read out as one: what it is, its state in words (the dot is only a color), and where it sends files.
    final spoken = [
      str(node['title']),
      if (str(node['detail']).isNotEmpty) str(node['detail']),
      if (problem.isNotEmpty) problem,
      if (flag(node['busy'])) Words.flowWorking,
      if (flag(node['off'])) Words.flowOff,
      for (final edge in out)
        ['${Words.flowSendsTo} ${str(nodes[str(edge['to'])]?['title'])}', if (str(edge['label']).isNotEmpty) str(edge['label']),
            if (flag(edge['manual'])) Words.flowByHand, if (str(edge['problem']).isNotEmpty) str(edge['problem'])].join(', '),
    ].join('. ');
    return Semantics(
      button: true,
      label: spoken,
      hint: Words.flowHint,
      excludeSemantics: true,
      child: Opacity(
      opacity: flag(node['off']) ? 0.6 : 1,
      child: Material(
        color: hub ? c.raised : c.panel,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(MfRadius.card),
          side: BorderSide(color: problem.isNotEmpty ? MfColors.warning : hub ? c.accent : c.border, width: hub ? 1.5 : 1),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Row(children: [
                _Glyph(node: node, size: 32),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(str(node['title']), style: TextStyle(color: c.text, fontSize: 14, fontWeight: FontWeight.w600)),
                    if (str(node['detail']).isNotEmpty) Muted(str(node['detail']), maxLines: 1),
                  ]),
                ),
                if (level.isNotEmpty) ...[MfStatusDot(level: level, pulse: flag(node['busy'])), const SizedBox(width: 6)],
                MfChevronRight(color: c.muted),
              ]),
              if (problem.isNotEmpty || str(node['note']).isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 6, left: 44),
                  child: Text(problem.isNotEmpty ? problem : str(node['note']),
                      maxLines: 2, overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: problem.isNotEmpty ? MfColors.warning : c.muted, fontSize: 12)),
                ),
              // A plugin at work: how far along, or a moving bar while it can't say (MediaFlo 1.19.0).
              if (flag(node['busy']) && str(node['kind']) == 'plugin')
                Padding(
                  padding: const EdgeInsets.only(top: 8, left: 44),
                  child: LinearProgressIndicator(
                    key: Key('flowProgress-${str(node['id'])}'),
                    minHeight: 3,
                    borderRadius: BorderRadius.circular(2),
                    color: c.accent,
                    backgroundColor: c.accent.withValues(alpha: 0.18),
                    value: node['progress'] is num && (node['progress'] as num) >= 0 ? (node['progress'] as num).toDouble() : null,
                  ),
                ),
              if (out.isNotEmpty) ...[
                const SizedBox(height: 8),
                Padding(
                  padding: const EdgeInsets.only(left: 44),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    for (final edge in out) _EdgeLine(edge: edge, to: nodes[str(edge['to'])]),
                  ]),
                ),
              ],
            ]),
          ),
        ),
      ),
      ),
    );
  }
}

/// Where a tile sends files: an arrow in the line's color, what it carries, and where it goes.
class _EdgeLine extends StatelessWidget {
  const _EdgeLine({required this.edge, required this.to});
  final Map<String, dynamic> edge;
  final Map<String, dynamic>? to;

  @override
  Widget build(BuildContext context) {
    final c = context.mf;
    final problem = str(edge['problem']);
    final color = problem.isNotEmpty
        ? MfColors.warning
        : str(edge['kind']) == 'metadata'
            ? MfColors.info
            : flag(edge['manual'])
                ? c.muted
                : c.accent;
    final label = [
      if (str(edge['label']).isNotEmpty) str(edge['label']),
      if (flag(edge['manual']) && !str(edge['label']).contains(Words.flowByHand)) Words.flowByHand,
      if (flag(edge['off'])) Words.flowOff,
    ].join(' · ');
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Padding(padding: const EdgeInsets.only(top: 1), child: Icon(flag(edge['moving']) ? Icons.double_arrow : Icons.arrow_forward, color: color, size: 14)),
        const SizedBox(width: 6),
        Expanded(
          child: Text.rich(
            TextSpan(children: [
              TextSpan(text: str(to?['title']), style: TextStyle(color: c.text, fontWeight: FontWeight.w600)),
              if (label.isNotEmpty) TextSpan(text: '  $label', style: TextStyle(color: c.muted)),
              // An icon rather than "⚠", which not every phone's font has.
              if (problem.isNotEmpty) ...[
                const TextSpan(text: '\n'),
                const WidgetSpan(
                    alignment: PlaceholderAlignment.middle,
                    child: Padding(
                        padding: EdgeInsets.only(right: 4),
                        child: Icon(Icons.warning_amber_rounded, color: MfColors.warning, size: 13))),
                TextSpan(text: problem, style: TextStyle(color: MfColors.warning)),
              ],
            ]),
            style: const TextStyle(fontSize: 12),
          ),
        ),
      ]),
    );
  }
}

/// A tile's picture: a plugin's icon in its color, MediaFlo's own, or a folder, drive, or server.
class _Glyph extends StatelessWidget {
  const _Glyph({required this.node, required this.size});
  final Map<String, dynamic> node;
  final double size;

  @override
  Widget build(BuildContext context) {
    final c = context.mf;
    if (str(node['kind']) == 'plugin') return MfPluginGlyph(icon: str(node['icon']), color: str(node['color']), size: size);
    if (str(node['kind']) == 'mediaflo') return MfLogo(size: size);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(color: c.sunken, borderRadius: BorderRadius.circular(8), border: Border.all(color: c.border)),
      child: Center(child: MfIcon(str(node['icon']).isEmpty ? 'folder' : str(node['icon']), color: c.text, size: size * 0.5)),
    );
  }
}
