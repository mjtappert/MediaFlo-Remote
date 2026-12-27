import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../api/models.dart';
import '../state/connection.dart';
import '../theme/mf_colors.dart';
import '../theme/widgets.dart';
import 'common.dart';
import 'file_page.dart';
import 'rename_page.dart';
import 'review_page.dart';
import 'words.dart';

/// The files in the list there, with their new names and match scores. Select some to match, remove or apply.
class FilesTab extends StatefulWidget {
  const FilesTab({super.key});

  @override
  State<FilesTab> createState() => _FilesTabState();
}

class _FilesTabState extends State<FilesTab> {
  final Set<String> _chosen = {};
  final _search = TextEditingController();
  Timer? _typing;
  String _filter = '';
  int _limit = 500;

  @override
  void dispose() {
    _typing?.cancel();
    _search.dispose();
    super.dispose();
  }

  /// Asks the computer for the files that match, a moment after typing stops.
  void _ask(RemoteConnection connection, {bool now = false}) {
    _typing?.cancel();
    void send() => connection.setView({'search': _search.text.trim(), 'filter': _filter, if (_limit != 500) 'limit': '$_limit'});
    now ? send() : _typing = Timer(const Duration(milliseconds: 400), send);
  }

  /// Whether [item] is one the search and filter ask for; MediaFlo 1.19.0 does this itself, earlier ones do not.
  bool _wanted(FileItem item) {
    final search = _search.text.trim().toLowerCase();
    if (search.isNotEmpty && !item.name.toLowerCase().contains(search) && !item.newName.toLowerCase().contains(search)) return false;
    return switch (_filter) {
      'matched' => item.matched,
      'unmatched' => !item.matched,
      'review' => const {'orange', 'red', 'yellow'}.contains(item.level),
      _ => true,
    };
  }

  @override
  Widget build(BuildContext context) {
    final connection = context.watch<RemoteConnection>();
    final state = connection.state!;
    final items = [for (final item in state.items) if (_wanted(item)) item];
    final matching = state.itemMatches >= 0 ? state.itemMatches : items.length;
    final asking = _search.text.trim().isNotEmpty || _filter.isNotEmpty;
    // Files that left the list there drop out of the selection.
    _chosen.retainAll({for (final i in items) i.id});
    final chosen = [for (final i in items) if (_chosen.contains(i.id) && !i.locked) i.id];
    final allChosen = items.isNotEmpty && items.every((i) => _chosen.contains(i.id) || i.locked);
    final usable = chosen.isNotEmpty && !state.busy;

    final list = RefreshIndicator(
      onRefresh: connection.refresh,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          if (state.itemTotal > 0 || state.items.isNotEmpty) ...[
            TextField(
              key: const Key('fileSearch'),
              controller: _search,
              onChanged: (_) {
                setState(() {});
                _ask(connection);
              },
              decoration: InputDecoration(
                isDense: true,
                hintText: Words.searchFiles,
                prefixIcon: const Icon(Icons.search, size: 18),
                suffixIcon: _search.text.isEmpty
                    ? null
                    : IconButton(
                        icon: const Icon(Icons.close, size: 18),
                        onPressed: () {
                          _search.clear();
                          setState(() {});
                          _ask(connection, now: true);
                        }),
              ),
            ),
            const SizedBox(height: 8),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(children: [
                for (final (key, label) in const [('', Words.filterAll), ('review', Words.filterReview), ('matched', Words.filterMatched), ('unmatched', Words.filterUnmatched)])
                  Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: ChoiceChip(
                      key: Key('filter-${key.isEmpty ? 'all' : key}'),
                      label: Text(label, style: const TextStyle(fontSize: 12.5)),
                      showCheckmark: false,
                      visualDensity: VisualDensity.compact,
                      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      selected: _filter == key,
                      onSelected: (_) {
                        setState(() {
                          _filter = key;
                          _limit = 500;
                        });
                        _ask(connection, now: true);
                      },
                    ),
                  ),
              ]),
            ),
            const SizedBox(height: 8),
          ],
          if (items.isNotEmpty) ...[
            Row(children: [
              CheckLabel(
                label: Words.selectAll,
                value: allChosen,
                onChanged: (on) => setState(() {
                  _chosen.clear();
                  if (on) _chosen.addAll([for (final i in items) if (!i.locked) i.id]);
                }),
              ),
              Expanded(child: Muted(chosen.isNotEmpty ? Words.selected(chosen.length)
                  : matching > items.length || (asking && state.itemTotal > items.length) ? Words.showing(items.length, matching)
                  : state.itemTotal > items.length ? Words.firstFiles(items.length, state.itemTotal) : Words.chooseFiles(items.length), maxLines: 2)),
            ]),
            const SizedBox(height: 4),
            const SizedBox(height: 10),
          ],
          MfListPanel(
            child: items.isEmpty
                ? asking
                    ? const SizedBox(height: 200, child: EmptyState(icon: 'search', title: Words.noMatchingFiles))
                    : const SizedBox(height: 260, child: EmptyState(icon: 'file', title: Words.noFilesTitle, detail: Words.noFiles))
                : Column(children: [
                    for (final item in items)
                      _FileRow(
                        item: item,
                        chosen: _chosen.contains(item.id),
                        onToggle: () => setState(() => _chosen.contains(item.id) ? _chosen.remove(item.id) : _chosen.add(item.id)),
                        onOpen: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => ChangeNotifierProvider.value(value: connection, child: FilePage(itemId: item.id)),
                          ),
                        ),
                      ),
                  ]),
          ),
          // A long list comes a few hundred at a time.
          if (state.itemMatches > items.length && state.itemMatches > 0) ...[
            const SizedBox(height: 10),
            Center(
              child: MfButton(
                key: const Key('showMore'),
                label: Words.showMore,
                onPressed: () {
                  setState(() => _limit += 500);
                  _ask(connection, now: true);
                },
              ),
            ),
          ],
        ],
      ),
    );
    // What to do with the chosen files sits in a bar under the list while any are chosen.
    return Column(children: [
      Expanded(child: list),
      if (chosen.isNotEmpty)
        SelectionBar(children: [
          Builder(
            builder: (button) => BarButton(
              label: Words.matchMenu,
              icon: 'wand',
              menu: true,
              onPressed: usable ? () => _matchMenu(button, connection, chosen) : null,
            ),
          ),
          BarButton(label: Words.renameShort, icon: 'rename', onPressed: usable ? () => _rename(connection, chosen, items) : null),
          BarButton(label: Words.removeShort, icon: 'remove', onPressed: usable ? () => _remove(connection, chosen) : null),
          BarButton(label: Words.apply, icon: 'check', primary: true, onPressed: usable ? () => _apply(connection, chosen) : null),
        ]),
    ]);
  }

  /// Match ▾: review the matches first, or take the top result for each, as Match all does.
  Future<void> _matchMenu(BuildContext button, RemoteConnection connection, List<String> ids) async {
    final c = context.mf;
    final choice = await showMenuBelow<String>(button, [
      for (final (value, label, tip) in const [
        ('review', Words.reviewMatches, Words.reviewMatchesTip),
        ('top', Words.matchTop, Words.matchTopTip),
      ])
        PopupMenuItem(
          value: value,
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
            Text(label, style: TextStyle(color: c.text, fontSize: 14, fontWeight: FontWeight.w600)),
            Muted(tip, size: 11.5),
          ]),
        ),
    ], minWidth: 320);
    if (!mounted || choice == null) return;
    if (choice == 'top') {
      await connection.perform('match', {'items': ids});
    } else {
      final used = await Navigator.push<bool>(
        context,
        MaterialPageRoute(builder: (_) => ChangeNotifierProvider.value(value: connection, child: ReviewPage(items: ids))),
      );
      if (used == true) setState(_chosen.clear);
    }
  }

  Future<void> _rename(RemoteConnection connection, List<String> ids, List<FileItem> items) async {
    final renamed = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => ChangeNotifierProvider.value(
          value: connection,
          child: RenamePage(items: ids, names: {for (final item in items) item.id: item.name}),
        ),
      ),
    );
    if (renamed == true) setState(_chosen.clear);
  }

  Future<void> _apply(RemoteConnection connection, List<String> ids) async {
    if (await applyFiles(context, connection, ids) && mounted) setState(_chosen.clear);
  }

  Future<void> _remove(RemoteConnection connection, List<String> ids) async {
    if (await confirm(context, Words.removeAsk(ids.length, connection.state!.name), title: Words.removeFilesTitle, ok: 'Remove', danger: true, hold: true)) {
      setState(_chosen.clear);
      await connection.perform('remove', {'items': ids});
    }
  }
}

class _FileRow extends StatelessWidget {
  const _FileRow({required this.item, required this.chosen, required this.onToggle, required this.onOpen});
  final FileItem item;
  final bool chosen;
  final VoidCallback onToggle;

  /// Opens the file's details; the tick box chooses it for Match, Remove, and Apply.
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final c = context.mf;
    final renamed = item.newName.isNotEmpty && item.newName != item.name;
    final score = item.matched && item.score > 0 ? [if (item.source.isNotEmpty) item.source, '${Words.score} ${item.score}'].join(' · ') : '';
    final row = Material(
      color: chosen ? c.selected : Colors.transparent,
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: onOpen,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(2, 6, 10, 8),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Checkbox(value: chosen, onChanged: item.locked ? null : (_) => onToggle()),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(renamed ? item.newName : item.name,
                      style: TextStyle(color: c.text, fontSize: 13, fontWeight: renamed ? FontWeight.w600 : FontWeight.w400)),
                  if (renamed) Padding(padding: const EdgeInsets.only(top: 2), child: Muted(item.name, size: 11)),
                  const SizedBox(height: 7),
                  Wrap(spacing: 10, runSpacing: 6, crossAxisAlignment: WrapCrossAlignment.center, children: [
                    MfPill(item.state, level: item.level),
                    if (score.isNotEmpty) Muted(score),
                  ]),
                ]),
              ),
            ),
            Padding(padding: const EdgeInsets.only(top: 12), child: MfChevronRight(color: c.muted)),
          ]),
        ),
      ),
    );
    // The desktop shows the full path and status on hover; a long press does it here.
    return item.status.isEmpty ? row : Tooltip(message: '${item.id}\n${item.status}', triggerMode: TooltipTriggerMode.longPress, child: row);
  }
}
