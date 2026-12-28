import 'dart:math' as math;
import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../api/models.dart';
import '../api/remote_api.dart';
import '../state/connection.dart';
import '../theme/mf_colors.dart';
import '../theme/mf_theme.dart';
import '../theme/widgets.dart';
import 'common.dart';
import 'words.dart';

/// The color of a tile's ring: red, orange, yellow, then green at 100 (the plugin protocol's thresholds).
Color percentColor(MfColors c, int percent) {
  if (percent >= 100) return MfColors.good;
  if (percent >= 75) return MfColors.yellow;
  if (percent >= 40) return MfColors.warning;
  return MfColors.bad;
}

/// A plugin image fetched when first built and kept in the connection's cache, or a blank with the first letter of
/// [title] until it arrives, when there is none, or when it could not be fetched.
class PluginImage extends StatefulWidget {
  const PluginImage({super.key, required this.plugin, required this.token, required this.title, this.size = 'small', this.fit = BoxFit.cover});
  final String plugin;
  final String token;
  final String title;
  final String size;
  final BoxFit fit;

  @override
  State<PluginImage> createState() => _PluginImageState();
}

class _PluginImageState extends State<PluginImage> {
  Uint8List? _bytes;
  Object? _asked;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _ask();
  }

  @override
  void didUpdateWidget(PluginImage old) {
    super.didUpdateWidget(old);
    if (old.token != widget.token || old.plugin != widget.plugin || old.size != widget.size) _ask();
  }

  void _ask() {
    final cache = context.read<RemoteConnection>().images;
    final key = (widget.plugin, widget.token, widget.size);
    if (_asked == key) return;
    _asked = key;
    _bytes = cache.peek(widget.plugin, widget.token, size: widget.size);
    if (_bytes != null || widget.token.isEmpty) return;
    cache.load(widget.plugin, widget.token, size: widget.size).then((bytes) {
      if (mounted && _asked == key && bytes != null) setState(() => _bytes = bytes);
    });
  }

  @override
  Widget build(BuildContext context) {
    final bytes = _bytes;
    if (bytes != null) return Image.memory(bytes, fit: widget.fit, gaplessPlayback: true, excludeFromSemantics: true);
    final c = context.mf;
    final trimmed = widget.title.trim();
    final letter = trimmed.isEmpty ? '' : String.fromCharCode(trimmed.runes.first).toUpperCase();
    return Container(
      color: c.sunken,
      alignment: Alignment.center,
      child: LayoutBuilder(
        builder: (context, box) => Text(
          letter,
          style: TextStyle(color: c.muted, fontSize: math.min(box.maxWidth, box.maxHeight) / 2.4, fontWeight: FontWeight.w600),
        ),
      ),
    );
  }
}

/// The items of a posters panel as a lazily built grid: 2 across on a narrow phone, more on wider screens.
class PosterGridSliver extends StatelessWidget {
  const PosterGridSliver({super.key, required this.panel, required this.chosen, required this.selectable, required this.onToggle, required this.onOpen});
  final PluginPanel panel;
  final Set<String> chosen;
  final bool selectable;
  final ValueChanged<PanelItem> onToggle;
  final ValueChanged<PanelItem> onOpen;

  @override
  Widget build(BuildContext context) {
    return SliverLayoutBuilder(builder: (context, constraints) {
      const gap = 10.0;
      final width = constraints.crossAxisExtent;
      final columns = math.max(2, (width / 160).floor());
      final tile = (width - gap * (columns - 1)) / columns;
      return SliverGrid(
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: columns,
          mainAxisSpacing: gap,
          crossAxisSpacing: gap,
          mainAxisExtent: tile * 1.5 + 50,
        ),
        delegate: SliverChildBuilderDelegate(
          (context, i) {
            final item = panel.items[i];
            return PosterTile(
              key: ValueKey(item.id),
              plugin: panel.id,
              item: item,
              selectable: selectable,
              chosen: chosen.contains(item.id),
              anyChosen: chosen.isNotEmpty,
              onToggle: () => onToggle(item),
              onOpen: () => onOpen(item),
            );
          },
          childCount: panel.items.length,
        ),
      );
    });
  }
}

class PosterTile extends StatelessWidget {
  const PosterTile({
    super.key,
    required this.plugin,
    required this.item,
    required this.selectable,
    required this.chosen,
    required this.anyChosen,
    required this.onToggle,
    required this.onOpen,
  });
  final String plugin;
  final PanelItem item;
  final bool selectable;
  final bool chosen;
  final bool anyChosen;
  final VoidCallback onToggle;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final c = context.mf;
    // Tapping opens the details page; once something is selected, or when there is no page, it toggles instead.
    final opens = item.opens && !(selectable && anyChosen);
    final VoidCallback? tap = opens ? onOpen : (selectable ? onToggle : null);
    final label = [
      Words.tileSelected(item.title, chosen),
      if (item.detail.isNotEmpty) item.detail,
      if (item.badge.isNotEmpty) item.badge,
      if (item.percent >= 0) Words.percentLabel(item.percent),
      if (item.status.isNotEmpty) item.status,
    ].join(', ');
    final showDot = item.status.isNotEmpty || (item.level.isNotEmpty && item.level != 'muted');
    return Semantics(
      button: tap != null,
      selected: chosen,
      label: label,
      onTapHint: opens ? Words.openDetails(item.title) : null,
      excludeSemantics: true,
      onTap: tap,
      onLongPress: selectable ? onToggle : null,
      child: InkWell(
        borderRadius: BorderRadius.circular(MfRadius.control),
        onTap: tap,
        onLongPress: selectable ? onToggle : null,
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Expanded(
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(MfRadius.control),
                border: Border.all(color: chosen ? c.accent : c.border, width: chosen ? 2 : 1),
              ),
              clipBehavior: Clip.antiAlias,
              child: Stack(fit: StackFit.expand, children: [
                PluginImage(plugin: plugin, token: item.image, title: item.title),
                if (item.badge.isNotEmpty)
                  Positioned(
                    left: 6,
                    top: 6,
                    right: item.percent >= 0 ? 38 : 6,
                    child: Align(alignment: Alignment.topLeft, child: _Corner(text: item.badge)),
                  ),
                if (item.percent >= 0) Positioned(right: 6, top: 6, child: _Ring(percent: item.percent)),
                if (showDot)
                  Positioned(
                    left: 8,
                    bottom: 8,
                    child: Container(
                      width: 10,
                      height: 10,
                      decoration: BoxDecoration(color: c.level(item.level), shape: BoxShape.circle, border: Border.all(color: Colors.black54)),
                    ),
                  ),
                if (selectable)
                  Positioned(
                    right: 6,
                    bottom: 6,
                    child: GestureDetector(
                      onTap: onToggle,
                      child: Container(
                        width: 24,
                        height: 24,
                        decoration: BoxDecoration(
                          color: chosen ? c.accent : Colors.black54,
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white70),
                        ),
                        child: chosen ? Icon(Icons.check, size: 16, color: c.accentText) : null,
                      ),
                    ),
                  ),
              ]),
            ),
          ),
          const SizedBox(height: 5),
          Text(item.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: c.text, fontSize: 12.5, fontWeight: FontWeight.w600)),
          if (item.detail.isNotEmpty) Muted(item.detail, size: 11, maxLines: 1),
        ]),
      ),
    );
  }
}

class _Corner extends StatelessWidget {
  const _Corner({required this.text});
  final String text;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
        decoration: BoxDecoration(color: Colors.black.withValues(alpha: 0.72), borderRadius: BorderRadius.circular(999)),
        child: Text(text, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w700)),
      );
}

class _Ring extends StatelessWidget {
  const _Ring({required this.percent});
  final int percent;

  @override
  Widget build(BuildContext context) {
    final tone = percentColor(context.mf, percent);
    return Container(
      key: const Key('percentRing'),
      width: 28,
      height: 28,
      decoration: BoxDecoration(color: Colors.black.withValues(alpha: 0.72), shape: BoxShape.circle),
      padding: const EdgeInsets.all(2),
      child: Stack(alignment: Alignment.center, children: [
        Positioned.fill(
          child: CircularProgressIndicator(value: percent.clamp(0, 100) / 100, strokeWidth: 3, color: tone, backgroundColor: Colors.white24),
        ),
        Text('$percent', style: const TextStyle(color: Colors.white, fontSize: 8, fontWeight: FontWeight.w700)),
      ]),
    );
  }
}

/// The page of one plugin item: asks for it, shows it, and runs its actions.
class PluginDetailsPage extends StatefulWidget {
  const PluginDetailsPage({super.key, required this.plugin, required this.item});
  final String plugin;
  final PanelItem item;

  @override
  State<PluginDetailsPage> createState() => _PluginDetailsPageState();
}

class _PluginDetailsPageState extends State<PluginDetailsPage> {
  PanelDetails? _details;
  String _message = '';
  bool _loading = true;
  bool _working = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    final connection = context.read<RemoteConnection>();
    PanelDetails? details;
    var message = '';
    try {
      final result = await connection.api.send('plugin_details', {'plugin': widget.plugin, 'item': widget.item.id});
      message = result.message;
      final raw = result.data['details'];
      if (raw is Map) details = PanelDetails.fromJson(Map<String, dynamic>.from(raw));
    } on RemoteException catch (e) {
      message = e.message;
    }
    if (!mounted) return;
    setState(() {
      // Keep the page already shown when a later ask fails.
      _details = details ?? _details;
      _message = details == null ? message : '';
      _loading = false;
    });
  }

  Future<void> _run(PanelDetails details, PanelAction a) async {
    if (a.confirm.isNotEmpty && !await confirm(context, a.confirm, title: a.label, ok: a.label, danger: a.danger)) return;
    if (!mounted) return;
    final connection = context.read<RemoteConnection>();
    setState(() => _working = true);
    final result = await connection.perform('plugin_action', {'plugin': widget.plugin, 'key': a.key, 'paths': <String>[], 'items': [details.id]});
    if (!mounted) return;
    if (result.message.isNotEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(result.message)));
    }
    await _load();
    if (mounted) setState(() => _working = false);
  }

  @override
  Widget build(BuildContext context) {
    final details = _details;
    final title = details != null && details.title.isNotEmpty ? details.title : widget.item.title;
    return Scaffold(
      appBar: AppBar(title: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis)),
      body: _loading
          ? const Center(
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                CircularProgressIndicator(),
                SizedBox(height: 12),
                Muted(Words.loadingDetails),
              ]),
            )
          : RefreshIndicator(
              onRefresh: _load,
              child: details == null
                  ? ListView(physics: const AlwaysScrollableScrollPhysics(), children: [
                      SizedBox(
                        height: 320,
                        child: EmptyState(icon: 'info', title: Words.noDetails, detail: _message.isEmpty ? Words.noDetailsHint : _message),
                      ),
                    ])
                  : _page(context, details),
            ),
    );
  }

  Widget _page(BuildContext context, PanelDetails d) {
    final c = context.mf;
    final plugin = widget.plugin;
    final title = d.title.isEmpty ? widget.item.title : d.title;
    final token = d.image.isNotEmpty ? d.image : widget.item.image;
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: EdgeInsets.zero,
      children: [
        Stack(children: [
          if (d.backdrop.isNotEmpty)
            Positioned.fill(
              child: ShaderMask(
                blendMode: BlendMode.dstIn,
                shaderCallback: (r) => const LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0x99FFFFFF), Color(0x00FFFFFF)],
                ).createShader(r),
                child: PluginImage(key: const Key('backdrop'), plugin: plugin, token: d.backdrop, title: '', size: 'large'),
              ),
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Container(
                width: 110,
                height: 165,
                decoration: BoxDecoration(borderRadius: BorderRadius.circular(MfRadius.control), border: Border.all(color: c.border)),
                clipBehavior: Clip.antiAlias,
                child: PluginImage(plugin: plugin, token: token, title: title),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Semantics(header: true, child: Text(title, style: TextStyle(color: c.text, fontSize: 18, fontWeight: FontWeight.w700))),
                  if (d.subtitle.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 4), child: Muted(d.subtitle, size: 13)),
                  if (d.badges.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 10),
                      child: Wrap(spacing: 6, runSpacing: 6, children: [for (final b in d.badges) MfPill(b.label, level: b.level)]),
                    ),
                ]),
              ),
            ]),
          ),
        ]),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            if (d.actions.isNotEmpty) ...[
              Wrap(spacing: 8, runSpacing: 8, children: [
                for (final a in d.actions)
                  MfButton(
                    label: a.label,
                    icon: a.icon.isEmpty ? null : a.icon,
                    tip: a.note.isEmpty ? null : a.note,
                    primary: a.primary,
                    danger: a.danger,
                    dense: true,
                    onPressed: a.enabled && !_working ? () => _run(d, a) : null,
                  ),
              ]),
              const SizedBox(height: 14),
            ],
            if (d.text.isNotEmpty)
              Padding(padding: const EdgeInsets.only(bottom: 14), child: Text(d.text, style: TextStyle(color: c.text, fontSize: 13.5, height: 1.4))),
            for (final s in d.sections) ..._section(c, s),
          ]),
        ),
      ],
    );
  }

  List<Widget> _section(MfColors c, DetailsSection s) => [
        if (s.heading.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 6, bottom: 8),
            child: Semantics(header: true, child: Text(s.heading, style: TextStyle(color: c.text, fontSize: 14, fontWeight: FontWeight.w700))),
          ),
        if (s.facts.isNotEmpty) FactGrid(facts: s.facts),
        if (s.rows.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: MfListPanel(
              child: Column(children: [
                for (final r in s.rows)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(12, 8, 10, 8),
                    child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(r.title, style: TextStyle(color: c.text, fontSize: 13)),
                          if (r.detail.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 2), child: Muted(r.detail, size: 11)),
                        ]),
                      ),
                      if (r.status.isNotEmpty) ...[const SizedBox(width: 8), MfPill(r.status, level: r.level)],
                    ]),
                  ),
              ]),
            ),
          ),
        const SizedBox(height: 10),
      ];
}

/// Fact tiles in an even grid: every tile in a column has the same width,
/// every tile in a row has the height of the tallest, and long values wrap.
class FactGrid extends StatelessWidget {
  const FactGrid({super.key, required this.facts});
  final List<DetailsFact> facts;

  static const double gap = 8;
  static const double minTile = 150;

  static int columnsFor(double width) => ((width + gap) / (minTile + gap)).floor().clamp(1, 4);

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, box) {
      final cols = columnsFor(box.maxWidth);
      final rows = <Widget>[];
      for (var i = 0; i < facts.length; i += cols) {
        final cells = <Widget>[];
        for (var j = 0; j < cols; j++) {
          if (j > 0) cells.add(const SizedBox(width: gap));
          final k = i + j;
          cells.add(Expanded(child: k < facts.length ? _FactTile(fact: facts[k]) : const SizedBox.shrink()));
        }
        if (rows.isNotEmpty) rows.add(const SizedBox(height: gap));
        rows.add(IntrinsicHeight(child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: cells)));
      }
      return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: rows);
    });
  }
}

class _FactTile extends StatelessWidget {
  const _FactTile({required this.fact});
  final DetailsFact fact;

  @override
  Widget build(BuildContext context) {
    final c = context.mf;
    return Semantics(
      container: true,
      label: [fact.label, fact.value, if (fact.badge.isNotEmpty) fact.badge].join(': '),
      excludeSemantics: true,
      child: Container(
        padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
        decoration: BoxDecoration(color: c.panel, borderRadius: BorderRadius.circular(10), border: Border.all(color: c.border)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
          if (fact.label.isNotEmpty) Muted(fact.label, size: 11),
          Text(fact.value, softWrap: true, style: TextStyle(color: c.text, fontSize: 13, fontWeight: FontWeight.w700)),
          if (fact.badge.isNotEmpty)
            Padding(padding: const EdgeInsets.only(top: 4), child: Align(alignment: Alignment.centerLeft, child: MfPill(fact.badge, level: fact.level))),
        ]),
      ),
    );
  }
}
