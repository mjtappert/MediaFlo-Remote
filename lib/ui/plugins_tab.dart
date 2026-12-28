import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../api/models.dart';
import '../logic/action_bar.dart';
import '../state/connection.dart';
import '../theme/mf_colors.dart';
import '../theme/mf_icon.dart';
import '../theme/mf_theme.dart';
import '../theme/widgets.dart';
import 'browse_page.dart';
import 'plugin_folder_page.dart';
import 'plugin_posters.dart';
import 'common.dart';
import 'words.dart';

/// The plugins there, as the desktop's Plugins page draws them on a narrow window: a chip for each plugin, then the
/// chosen one with what it is doing, its actions, its settings and its queue.
class PluginsTab extends StatefulWidget {
  const PluginsTab({super.key});

  @override
  State<PluginsTab> createState() => _PluginsTabState();
}

class _PluginsTabState extends State<PluginsTab> {
  String _panelId = '';
  final Set<String> _chosen = {};

  @override
  Widget build(BuildContext context) {
    final connection = context.watch<RemoteConnection>();
    final state = connection.state!;
    final panels = state.panels;
    final activity = {for (final a in state.plugins) a.key: a};
    if (panels.isEmpty && state.plugins.isEmpty) {
      return const EmptyState(icon: 'apps', title: Words.noPanelsTitle, detail: Words.noPanels);
    }
    // The plugin chosen, else the first.
    final panel = panels.where((p) => p.id == _panelId).firstOrNull ?? panels.firstOrNull;
    final shownActivity = panel != null
        ? [for (final key in panel.activityKeys) ?activity[key]]
        : (panels.isEmpty ? state.plugins : <PluginActivity>[]);
    if (panel != null) _chosen.retainAll({for (final i in panel.items) i.id});

    final posters = panel != null && _posters(state, panel);
    final children = <Widget>[
          if (panels.length > 1) ...[
            MfFadingRow(children: [
              for (final p in panels)
                _PluginChip(
                  panel: p,
                  busy: p.activityKeys.any(activity.containsKey),
                  selected: p.id == panel?.id,
                  onTap: () => setState(() {
                    if (_panelId != p.id) _chosen.clear();
                    _panelId = p.id;
                  }),
                ),
            ]),
            const SizedBox(height: 12),
            Divider(color: context.mf.border, height: 1),
            const SizedBox(height: 16),
          ],
          if (panel != null) ...[
            _heading(context, panel, activity),
            const SizedBox(height: 10),
          ],
          for (final a in shownActivity) Padding(padding: const EdgeInsets.only(bottom: 10), child: _ActivityCard(activity: a)),
          if (panel != null) ..._body(context, connection, state, panel, busy: panel.activityKeys.any(activity.containsKey), posters: posters),
    ];
    return RefreshIndicator(
      onRefresh: connection.refresh,
      child: posters
          // The grid is a sliver so its tiles, and their posters, are built only as they scroll into view.
          ? CustomScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              slivers: [
                SliverPadding(padding: const EdgeInsets.fromLTRB(16, 12, 16, 0), sliver: SliverList(delegate: SliverChildListDelegate(children))),
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                  sliver: PosterGridSliver(
                    panel: panel,
                    chosen: _chosen,
                    selectable: panel.actions.any((a) => a.items),
                    onToggle: (i) => setState(() => _chosen.contains(i.id) ? _chosen.remove(i.id) : _chosen.add(i.id)),
                    onOpen: (i) => _openDetails(context, connection, panel, i),
                  ),
                ),
              ],
            )
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
              physics: const AlwaysScrollableScrollPhysics(),
              children: children,
            ),
    );
  }

  /// Whether [panel] is drawn as posters: it asks for them, this MediaFlo can send them, and there are items.
  bool _posters(RemoteState state, PluginPanel panel) =>
      panel.layout == 'posters' && state.pluginImages && panel.open && panel.remote && panel.items.isNotEmpty;

  void _openDetails(BuildContext context, RemoteConnection connection, PluginPanel panel, PanelItem item) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ChangeNotifierProvider.value(value: connection, child: PluginDetailsPage(plugin: panel.id, item: item)),
      ),
    );
  }

  Widget _heading(BuildContext context, PluginPanel panel, Map<String, PluginActivity> activity) {
    final c = context.mf;
    final summary = panel.summary.isNotEmpty
        ? panel.summary
        : panel.activityKeys.map((k) => activity[k]?.detail ?? '').firstWhere((d) => d.isNotEmpty, orElse: () => '');
    return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      MfPluginGlyph(icon: panel.icon, symbol: panel.symbol, color: panel.color, size: 34),
      const SizedBox(width: 10),
      Expanded(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(panel.name, style: TextStyle(color: c.text, fontSize: 16, fontWeight: FontWeight.w600)),
          if (summary.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 2), child: Muted(summary)),
        ]),
      ),
    ]);
  }

  List<Widget> _body(BuildContext context, RemoteConnection connection, RemoteState state, PluginPanel panel, {bool busy = false, bool posters = false}) {
    final c = context.mf;
    if (!panel.open) {
      return [
        SizedBox(
          height: 240,
          child: EmptyState(
            icon: 'power',
            title: Words.notOpen,
            detail: Words.startPluginTip,
            action: MfButton(
              label: Words.startPlugin,
              icon: 'play',
              primary: true,
              onPressed: state.busy ? null : () => connection.perform('start_plugin', {'plugin': panel.id}),
            ),
          ),
        ),
      ];
    }
    if (!panel.remote) {
      return [const SizedBox(height: 240, child: EmptyState(icon: 'warning', title: Words.noRemote, detail: Words.noRemoteDetails))];
    }
    final bar = actionBar(panel.actions, anyChosen: _chosen.isNotEmpty);
    final notes = actionNotes(bar);
    final itemActions = panel.actions.any((a) => a.items);
    final allChosen = panel.items.isNotEmpty && panel.items.every((i) => _chosen.contains(i.id));
    // While the plugin works, actions it can't take now are greyed; say so once, above them.
    final limited = busy && panel.actions.any((a) => !a.enabled);
    return [
      if (limited) ...[
        MfBanner(key: const Key('pluginBusy'), level: 'accent', title: Words.pluginBusy(panel.name), detail: Words.pluginBusyDetail),
        const SizedBox(height: 10),
      ],
      if (bar.isNotEmpty) _grid(context, connection, panel, bar),
      for (final note in notes)
        Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Padding(padding: const EdgeInsets.only(top: 1), child: MfIcon('info', color: c.muted, size: 15)),
            const SizedBox(width: 6),
            Expanded(child: Muted(note)),
          ]),
        ),
      if (panel.settings.isNotEmpty) ...[
        const SizedBox(height: 12),
        MfCard(
          title: Words.pluginSettings,
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            for (final s in panel.settings)
              _SettingRow(
                key: ValueKey(s.key),
                setting: s,
                onChanged: (v) => connection.perform('plugin_setting', {'plugin': panel.id, 'key': s.key, 'value': v}),
                onBrowse: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => ChangeNotifierProvider.value(
                      value: connection,
                      child: PluginFolderPage(panelId: panel.id, settingKey: s.key),
                    ),
                  ),
                ),
              ),
          ]),
        ),
      ],
      const SizedBox(height: 12),
      Row(children: [
        if (itemActions && panel.items.isNotEmpty)
          CheckLabel(
            label: Words.selectAll,
            value: allChosen,
            onChanged: (on) => setState(() {
              _chosen.clear();
              if (on) _chosen.addAll(panel.items.map((i) => i.id));
            }),
          )
        else
          Padding(
            padding: const EdgeInsets.only(right: 10),
            child: Text(Words.pluginFiles, style: TextStyle(color: c.text, fontSize: 13, fontWeight: FontWeight.w600)),
          ),
        if (panel.items.isNotEmpty)
          Expanded(child: Muted(_chosen.isNotEmpty ? Words.selected(_chosen.length) : Words.fileCount(panel.items.length), maxLines: 1)),
      ]),
      const SizedBox(height: 6),
      if (!posters) MfListPanel(
        child: panel.items.isEmpty
            ? const SizedBox(height: 150, child: EmptyState(icon: 'video', title: Words.noPluginFiles, detail: Words.noPluginFilesHint))
            : Column(children: [
                for (final item in panel.items)
                  _QueueRow(
                    item: item,
                    selectable: itemActions,
                    chosen: _chosen.contains(item.id),
                    onToggle: () => setState(() => _chosen.contains(item.id) ? _chosen.remove(item.id) : _chosen.add(item.id)),
                  ),
              ]),
      ),
    ];
  }

  /// The plugin's main action across the width, and the rest in equal widths below it.
  Widget _grid(BuildContext context, RemoteConnection connection, PluginPanel panel, List<ActionEntry> bar) {
    final main = bar.indexWhere((entry) => !entry.menu && entry.first.primary);
    return ActionGrid(
      main: main < 0 ? null : _entry(context, connection, panel, bar[main]),
      others: [for (final (i, entry) in bar.indexed) if (i != main) _entry(context, connection, panel, entry)],
    );
  }

  Widget _entry(BuildContext context, RemoteConnection connection, PluginPanel panel, ActionEntry entry) {
    if (!entry.menu) {
      final a = entry.first;
      return MfButton(
        label: a.label,
        icon: actionIcon(a),
        tip: a.note.isEmpty ? null : a.note,
        primary: a.primary,
        danger: a.danger,
        dense: true,
        onPressed: entry.enabled ? () => _run(context, connection, panel, a) : null,
      );
    }
    return _ActionMenu(
      entry: entry,
      anyChosen: _chosen.isNotEmpty,
      onSelected: (a) => _run(context, connection, panel, a),
    );
  }

  /// Runs a plugin action as the desktop does: choose files or a folder there first when it asks for them, then
  /// confirm when it asks to, then send it with the chosen queue items.
  Future<void> _run(BuildContext context, RemoteConnection connection, PluginPanel panel, PanelAction a) async {
    var paths = <String>[];
    if (a.pick != PickKind.none) {
      final picked = await Navigator.push<List<String>>(
        context,
        MaterialPageRoute(
          builder: (_) => BrowsePage(
            api: connection.api,
            action: a,
            places: connection.state?.places ?? const [],
          ),
        ),
      );
      if (picked == null || picked.isEmpty) return;
      paths = picked;
    }
    if (!context.mounted) return;
    if (a.confirm.isNotEmpty && !await confirm(context, a.confirm, title: a.label, ok: a.label, danger: a.danger)) return;
    final items = a.items ? [for (final i in panel.items) if (_chosen.contains(i.id)) i.id] : <String>[];
    if (a.items) setState(_chosen.clear);
    await connection.perform('plugin_action', {'plugin': panel.id, 'key': a.key, 'paths': paths, 'items': items});
  }
}

class _PluginChip extends StatelessWidget {
  const _PluginChip({required this.panel, required this.busy, required this.selected, required this.onTap});
  final PluginPanel panel;
  final bool busy;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.mf;
    return Semantics(
      button: true,
      selected: selected,
      label: panel.name,
      excludeSemantics: true,
      child: InkWell(
        borderRadius: BorderRadius.circular(999),
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 38),
          padding: const EdgeInsets.fromLTRB(6, 4, 12, 4),
          decoration: BoxDecoration(
            color: selected ? c.selected : Colors.transparent,
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: selected ? c.accent : c.border),
          ),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            MfPluginGlyph(icon: panel.icon, symbol: panel.symbol, color: panel.color, size: 24),
            const SizedBox(width: 8),
            Text(panel.name, style: TextStyle(color: c.text, fontSize: 13, fontWeight: FontWeight.w600)),
            if (busy) ...[const SizedBox(width: 8), const MfStatusDot(level: 'accent', pulse: true)],
          ]),
        ),
      ),
    );
  }
}

/// A menu of related actions, such as Rip ▾, or the More menu.
class _ActionMenu extends StatelessWidget {
  const _ActionMenu({required this.entry, required this.anyChosen, required this.onSelected});
  final ActionEntry entry;
  final bool anyChosen;
  final ValueChanged<PanelAction> onSelected;

  @override
  Widget build(BuildContext context) {
    final c = context.mf;
    return PopupMenuButton<PanelAction>(
      enabled: entry.enabled,
      tooltip: entry.more ? Words.moreActionsTip : entry.label,
      position: PopupMenuPosition.under,
      onSelected: onSelected,
      itemBuilder: (_) => [
        for (final a in entry.actions)
          PopupMenuItem(
            value: a,
            enabled: a.enabled && !needsItems(a, anyChosen),
            child: a.note.isEmpty
                ? Text(a.label)
                : Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                    Text(a.label),
                    Text(a.note, style: TextStyle(color: c.muted, fontSize: 11)),
                  ]),
          ),
      ],
      child: Opacity(
        opacity: entry.enabled ? 1 : 0.48,
        child: Container(
          constraints: const BoxConstraints(minHeight: 40, minWidth: 72),
          padding: const EdgeInsets.symmetric(horizontal: 8),
          alignment: Alignment.center,
          decoration: BoxDecoration(borderRadius: BorderRadius.circular(MfRadius.control), border: Border.all(color: c.border)),
          child: Row(mainAxisSize: MainAxisSize.min, mainAxisAlignment: MainAxisAlignment.center, children: [
            Text(entry.label, style: TextStyle(color: c.text, fontSize: 14, fontWeight: FontWeight.w600)),
            const SizedBox(width: 6),
            MfCaret(color: c.text),
          ]),
        ),
      ),
    );
  }
}

/// What a plugin is doing, with pause, resume and stop.
class _ActivityCard extends StatelessWidget {
  const _ActivityCard({required this.activity});
  final PluginActivity activity;

  @override
  Widget build(BuildContext context) {
    final c = context.mf;
    final connection = context.read<RemoteConnection>();
    final plugin = {'plugin': activity.key};
    final value = activity.value ?? 0;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: c.panel, borderRadius: BorderRadius.circular(12), border: Border.all(color: c.border)),
      child: Row(children: [
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(activity.title, style: TextStyle(color: c.text, fontSize: 13, fontWeight: FontWeight.w600)),
            if (activity.detail.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 4), child: Muted(activity.detail)),
            const SizedBox(height: 8),
            LinearProgressIndicator(value: activity.busy && value <= 0 ? null : value, borderRadius: BorderRadius.circular(3)),
          ]),
        ),
        // The desktop shows these as icons on a narrow window.
        if (activity.canPause) ...[const SizedBox(width: 8), MfButton(icon: 'pause', tip: Words.pause, onPressed: () => connection.perform('pause_plugin', plugin))],
        if (activity.canResume) ...[const SizedBox(width: 8), MfButton(icon: 'play', tip: Words.resume, onPressed: () => connection.perform('resume_plugin', plugin))],
        if (activity.canStop) ...[
          const SizedBox(width: 8),
          MfButton(
            icon: 'stop',
            tip: Words.stop,
            onPressed: () async {
              if (await confirm(context, Words.stopAsk, title: Words.stopTitle, ok: Words.stop, danger: true)) {
                await connection.perform('stop_plugin', plugin);
              }
            },
          ),
        ],
      ]),
    );
  }
}

class _QueueRow extends StatelessWidget {
  const _QueueRow({required this.item, required this.selectable, required this.chosen, required this.onToggle});
  final PanelItem item;
  final bool selectable;
  final bool chosen;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final c = context.mf;
    return Material(
      color: chosen ? c.selected : Colors.transparent,
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: selectable ? onToggle : null,
        child: Padding(
          padding: EdgeInsets.fromLTRB(selectable ? 2 : 12, 6, 10, 8),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            if (selectable) Checkbox(value: chosen, onChanged: (_) => onToggle()),
            Expanded(
              child: Padding(
                padding: EdgeInsets.only(top: selectable ? 6 : 2),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Expanded(child: Text(item.title, maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(color: c.text, fontSize: 13))),
                    if (item.status.isNotEmpty) ...[const SizedBox(width: 8), MfPill(item.status, level: item.level)],
                  ]),
                  if (item.detail.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 2), child: Muted(item.detail, size: 11, maxLines: 1)),
                  if (item.progress >= 0)
                    Padding(padding: const EdgeInsets.only(top: 8), child: LinearProgressIndicator(value: item.progress, borderRadius: BorderRadius.circular(3))),
                ]),
              ),
            ),
          ]),
        ),
      ),
    );
  }
}

class _SettingRow extends StatefulWidget {
  const _SettingRow({super.key, required this.setting, required this.onChanged, this.onBrowse});
  final PanelSetting setting;
  final void Function(Object value) onChanged;

  /// Opens the folders the plugin can see, for a browsable folder setting.
  final VoidCallback? onBrowse;

  @override
  State<_SettingRow> createState() => _SettingRowState();
}

class _SettingRowState extends State<_SettingRow> {
  late final TextEditingController _text = TextEditingController(text: '${widget.setting.value}');
  final FocusNode _focus = FocusNode();

  @override
  void didUpdateWidget(_SettingRow old) {
    super.didUpdateWidget(old);
    final typed = widget.setting.type == SettingType.text || widget.setting.type == SettingType.folder;
    if (typed && !_focus.hasFocus && _text.text != '${widget.setting.value}') {
      _text.text = '${widget.setting.value}';
    }
  }

  @override
  void dispose() {
    _text.dispose();
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.mf;
    final s = widget.setting;
    final label = Text(s.label, style: TextStyle(color: c.text, fontSize: 13));
    final Widget body = switch (s.type) {
      SettingType.switchType => Row(children: [
          Expanded(child: label),
          MfSwitch(value: s.value == true, onChanged: s.enabled ? (v) => widget.onChanged(v) : null),
        ]),
      SettingType.choice => Row(children: [
          Expanded(child: label),
          const SizedBox(width: 10),
          PopupMenuButton<String>(
            enabled: s.enabled,
            position: PopupMenuPosition.under,
            onSelected: widget.onChanged,
            itemBuilder: (_) => [for (final o in s.options) PopupMenuItem(value: o.value, child: Text(o.label))],
            child: Container(
              constraints: const BoxConstraints(minHeight: 40, maxWidth: 200),
              padding: const EdgeInsets.fromLTRB(12, 0, 10, 0),
              decoration: BoxDecoration(color: c.field, borderRadius: BorderRadius.circular(MfRadius.control), border: Border.all(color: c.line)),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                Flexible(
                  child: Text(
                    s.options.where((o) => o.value == s.value).firstOrNull?.label ?? '${s.value}',
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: c.text, fontSize: 13),
                  ),
                ),
                const SizedBox(width: 10),
                MfChevron(color: c.muted),
              ]),
            ),
          ),
        ]),
      SettingType.number => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(s.label, style: TextStyle(color: c.muted, fontSize: 12)),
          const SizedBox(height: 4),
          MfStepper(
            value: s.value as int,
            minimum: s.minimum,
            maximum: s.maximum,
            suffix: s.suffix,
            label: s.label,
            onChanged: s.enabled ? (v) => widget.onChanged(v) : null,
          ),
        ]),
      SettingType.folder => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          label,
          const SizedBox(height: 4),
          Row(children: [
            Expanded(
              child: TextField(
                controller: _text,
                focusNode: _focus,
                enabled: s.enabled,
                autocorrect: false,
                keyboardType: TextInputType.url,
                decoration: InputDecoration(hintText: s.placeholder),
                onSubmitted: (v) {
                  if (v != '${s.value}') widget.onChanged(v);
                },
              ),
            ),
            if (s.browse) ...[
              const SizedBox(width: 8),
              MfButton(label: Words.browse, icon: 'folder', tip: Words.browseTip, onPressed: s.enabled ? widget.onBrowse : null),
            ],
          ]),
        ]),
      SettingType.text => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          label,
          const SizedBox(height: 4),
          TextField(
            controller: _text,
            focusNode: _focus,
            enabled: s.enabled,
            autocorrect: false,
            decoration: InputDecoration(hintText: s.placeholder),
            onSubmitted: (v) {
              if (v != '${s.value}') widget.onChanged(v);
            },
          ),
        ]),
    };
    return Opacity(
      opacity: s.enabled ? 1 : 0.48,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 5),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          body,
          if (s.note.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 3), child: Muted(s.note, size: 11)),
        ]),
      ),
    );
  }
}
