import 'dart:async';
import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../api/models.dart';
import '../api/remote_api.dart';
import '../state/app_prefs.dart';
import '../state/connection.dart';
import '../theme/mf_colors.dart';
import '../theme/mf_icon.dart';
import '../theme/mf_theme.dart';
import '../theme/widgets.dart';
import 'common.dart';
import 'frame_page.dart';
import 'words.dart';

/// One file before applying, as the desktop's inspector shows it: what it is matched to, what applying will change,
/// its new name, metadata, artwork and subtitles. The match, name, artwork and subtitles can be changed here, through
/// the same checks the desktop makes; nothing is written until the file is applied.
class FilePage extends StatefulWidget {
  const FilePage({super.key, required this.itemId});
  final String itemId;

  @override
  State<FilePage> createState() => _FilePageState();
}

class _FilePageState extends State<FilePage> {
  FileDetails? _details;
  String _problem = '';
  Timer? _timer;
  bool _fetching = false;
  late final TextEditingController _name = TextEditingController();
  late final TextEditingController _query = TextEditingController();
  final FocusNode _nameFocus = FocusNode();
  final FocusNode _queryFocus = FocusNode();
  String _kind = 'movie';
  int _season = 0;
  int _episode = 0;
  bool _searchOpen = false;

  /// The cards that are open; Match and What applying changes start open.
  // Which cards are open, as last left (AppPrefs.openCards).
  late final Set<String> _open = {...context.read<AppPrefs>().openCards};
  bool _allFields = false;
  final Set<String> _expandedFields = {};

  RemoteConnection get _connection => context.read<RemoteConnection>();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      // Every second while something is being looked up there, else every few seconds.
      if ((_details?.busy ?? false) || timer.tick % 3 == 0) _load();
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _name.dispose();
    _query.dispose();
    _nameFocus.dispose();
    _queryFocus.dispose();
    super.dispose();
  }

  /// Asks for the file's details without refreshing the whole computer's state.
  Future<void> _load() async {
    if (_fetching || !mounted) return;
    _fetching = true;
    try {
      // Artwork already shown is not sent again (MediaFlo 1.18.3 and later).
      final known = str(_details?.artwork['imageKey']);
      final result = await _connection.api.send('file_details', {'item': widget.itemId, if (known.isNotEmpty) 'artworkKey': known});
      if (!mounted) return;
      final raw = result.data['details'];
      setState(() {
        if (raw is Map) {
          final fresh = Map<String, dynamic>.from(raw);
          final art = fresh['artwork'];
          if (art is Map && flag(art['imageSame']) && str(art['imageKey']) == known) {
            fresh['artwork'] = {...Map<String, dynamic>.from(art), 'image': _details?.artwork['image']};
          }
          final details = FileDetails(fresh);
          final first = _details == null;
          _details = details;
          _problem = '';
          if (!_nameFocus.hasFocus) _name.text = details.newName;
          if (first || !_searchOpen) {
            _query.text = details.query;
            _kind = details.kind == 'tv' ? 'tv' : 'movie';
            _season = details.season;
            _episode = details.episode;
          }
        } else {
          _problem = result.message.isNotEmpty ? result.message : Words.needsNewer;
        }
      });
    } on RemoteException catch (e) {
      if (mounted) setState(() => _problem = e.message);
    } finally {
      _fetching = false;
    }
  }

  /// Runs an action on this file, then shows its details again at once.
  Future<ActionResult> _do(String action, [Map<String, Object?> values = const {}]) async {
    final result = await _connection.perform(action, {'item': widget.itemId, ...values});
    await _load();
    return result;
  }

  @override
  Widget build(BuildContext context) {
    final c = context.mf;
    final connection = context.watch<RemoteConnection>();
    final details = _details;
    final notice = connection.notice;
    return Scaffold(
      appBar: AppBar(title: const Text(Words.fileTitle)),
      body: SafeArea(
        child: details == null
            ? EmptyState(icon: 'file', busy: _problem.isEmpty, title: _problem.isEmpty ? Words.loading : _problem)
            : RefreshIndicator(
                onRefresh: _load,
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
                  children: [
                    if (notice != null)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: GestureDetector(onTap: connection.dismissNotice, child: MfBanner(level: notice.level, title: notice.message)),
                      ),
                    _header(c, details),
                    const SizedBox(height: 14),
                    if (!details.sidecar) ...[_match(c, details), const SizedBox(height: 10)],
                    _changes(c, details),
                    const SizedBox(height: 10),
                    _nameCard(c, details),
                    if (!details.sidecar && details.fields.isNotEmpty) ...[const SizedBox(height: 10), _metadata(c, details)],
                    if (!details.sidecar) ...[const SizedBox(height: 10), _artwork(c, details)],
                    if (details.serverArt.isNotEmpty) ...[const SizedBox(height: 10), _serverArt(c, details)],
                    if (!details.sidecar) ...[const SizedBox(height: 10), _subtitles(c, details)],
                  ],
                ),
              ),
      ),
    );
  }

  void _toggle(String card) {
    setState(() => _open.contains(card) ? _open.remove(card) : _open.add(card));
    context.read<AppPrefs>().setOpenCards(_open);
  }

  /// The poster, what the file is, its status, and Apply this file.
  Widget _header(MfColors c, FileDetails d) {
    final card = d.card;
    final title = card != null && str(card['title']).isNotEmpty ? str(card['title']) : d.newName;
    final meta = card != null ? str(card['meta']) : '';
    final score = d.matched && d.score > 0 ? [if (d.source.isNotEmpty) d.source, '${Words.score} ${d.score}'].join(' · ') : '';
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        if (!d.sidecar) ...[
          GestureDetector(
            key: const Key('filePoster'),
            onTap: d.poster.isEmpty ? null : () => showPoster(context, d.poster),
            child: Poster(url: d.poster, width: 92),
          ),
          const SizedBox(width: 14),
        ],
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, style: TextStyle(color: c.text, fontSize: 17, fontWeight: FontWeight.w700)),
            if (meta.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 3), child: Muted(meta, size: 12.5)),
            const SizedBox(height: 8),
            Wrap(spacing: 10, runSpacing: 6, crossAxisAlignment: WrapCrossAlignment.center, children: [
              MfPill(d.status, level: d.level),
              if (score.isNotEmpty) Muted(score),
            ]),
            const SizedBox(height: 8),
            Text(d.newName, style: TextStyle(color: c.text, fontSize: 12.5)),
            if (d.newName != d.name) Padding(padding: const EdgeInsets.only(top: 2), child: Muted(d.name, size: 11.5)),
            // What applying does, in one line (MediaFlo 1.19.0 there).
            if ((d.summaryFor('diff') ?? '').isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(d.summaryFor('diff')!, key: const Key('fileDiff'),
                    style: TextStyle(color: c.accent, fontSize: 12.5, fontWeight: FontWeight.w600)),
              ),
          ]),
        ),
      ]),
      const SizedBox(height: 12),
      MfButton(
        label: Words.applyThis,
        icon: 'check',
        primary: true,
        onPressed: d.editable && d.problem.isEmpty ? () => _apply(d) : null,
      ),
    ]);
  }

  Future<void> _apply(FileDetails d) async {
    await applyFiles(context, _connection, [widget.itemId]);
    await _load();
  }

  // The match, and searching again.

  Widget _match(MfColors c, FileDetails d) {
    final card = d.card;
    return MfFoldCard(
      title: Words.matchSection,
      summary: d.summaryFor('match') ?? str(d.banner['headline']),
      trailing: MfStatusDot(level: str(d.banner['level']).isEmpty ? 'muted' : str(d.banner['level'])),
      open: _open.contains('match'),
      onToggle: () => _toggle('match'),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        if (str(d.banner['details']).isNotEmpty) Muted(str(d.banner['details'])),
        if (card != null && str(card['overview']).isNotEmpty)
          Padding(padding: const EdgeInsets.only(top: 8), child: Text(str(card['overview']), style: TextStyle(color: c.text, fontSize: 13, height: 1.35))),
        if (d.episodeOrder.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 6), child: Muted('Episode order: ${d.episodeOrder}')),
        const SizedBox(height: 12),
        ActionGrid(others: [
          MfButton(
            label: Words.searchAgain,
            icon: 'search',
            tip: Words.searchTip,
            opensMenu: !_searchOpen,
            dense: true,
            onPressed: d.editable ? () => setState(() => _searchOpen = !_searchOpen) : null,
          ),
          if (d.link.isNotEmpty)
            MfButton(
              label: '${Words.openSource} ${d.source}',
              icon: 'export',
              dense: true,
              onPressed: () => launchUrl(Uri.parse(d.link), mode: LaunchMode.externalApplication),
            ),
        ]),
        if (_searchOpen) ...[const SizedBox(height: 12), _searchForm(c, d)],
        if (d.searching || d.results.isNotEmpty || str(d.search['error']).isNotEmpty) ...[
          const SizedBox(height: 12),
          _results(c, d),
        ],
      ]),
    );
  }

  Widget _searchForm(MfColors c, FileDetails d) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text(Words.searchFor, style: TextStyle(color: c.muted, fontSize: 12, fontWeight: FontWeight.w600)),
        const SizedBox(height: 5),
        TextField(
          controller: _query,
          focusNode: _queryFocus,
          autocorrect: false,
          textInputAction: TextInputAction.search,
          onSubmitted: (_) => _search(),
        ),
        const SizedBox(height: 10),
        Row(children: [
          for (final (kind, label) in const [('movie', Words.movie), ('tv', Words.tv)]) ...[
            ChoiceChip(
              label: Text(label),
              selected: _kind == kind,
              onSelected: (_) => setState(() => _kind = kind),
              selectedColor: c.selected,
              side: BorderSide(color: _kind == kind ? c.accent : c.border),
              showCheckmark: false,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
            ),
            const SizedBox(width: 8),
          ],
        ]),
        if (_kind == 'tv') ...[
          const SizedBox(height: 10),
          Wrap(spacing: 16, runSpacing: 10, children: [
            _number(c, Words.season, _season, (v) => setState(() => _season = v)),
            _number(c, Words.episode, _episode, (v) => setState(() => _episode = v)),
          ]),
        ],
        const SizedBox(height: 12),
        MfButton(label: Words.search, icon: 'search', primary: true, onPressed: d.searching ? null : _search),
      ]);

  Widget _number(MfColors c, String label, int value, ValueChanged<int> changed) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: TextStyle(color: c.muted, fontSize: 12)),
          const SizedBox(height: 4),
          MfStepper(value: value, minimum: 0, maximum: 9999, label: label, onChanged: changed),
        ],
      );

  Future<void> _search() async {
    FocusScope.of(context).unfocus();
    await _do('file_search', {
      'query': _query.text.trim(),
      'kind': _kind,
      if (_kind == 'tv') 'season': _season,
      if (_kind == 'tv') 'episode': _episode,
    });
  }

  Widget _results(MfColors c, FileDetails d) {
    final error = str(d.search['error']);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Text(Words.results, style: TextStyle(color: c.text, fontSize: 13, fontWeight: FontWeight.w600)),
      const SizedBox(height: 6),
      if (d.searching) const LinearProgressIndicator(minHeight: 3),
      if (!d.searching && error.isNotEmpty) MfBanner(level: 'orange', title: error),
      MfListPanel(
        child: Column(children: [
          for (final result in d.results)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Padding(padding: const EdgeInsets.fromLTRB(6, 6, 0, 6), child: Poster(url: str(result['poster']), width: 46)),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(10, 6, 8, 6),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text([str(result['title']), if (str(result['year']).isNotEmpty) str(result['year'])].join(' · '),
                          style: TextStyle(color: c.text, fontSize: 13, fontWeight: FontWeight.w600)),
                      Muted([
                        str(result['source']),
                        if (str(result['episode']).isNotEmpty) str(result['episode']),
                        if (whole(result['score']) > 0) '${Words.score} ${whole(result['score'])}',
                      ].join(' · ')),
                      if (str(result['overview']).isNotEmpty)
                        Padding(padding: const EdgeInsets.only(top: 3), child: Muted(str(result['overview']), maxLines: 2)),
                    ]),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.only(top: 4, right: 4),
                  child: MfButton(
                    label: Words.useResult,
                    compact: true,
                    onPressed: d.editable ? () => _do('file_choose', {'result': whole(result['index'])}) : null,
                  ),
                ),
              ]),
            ),
        ]),
      ),
    ]);
  }

  // What applying will change.

  Widget _changes(MfColors c, FileDetails d) => MfFoldCard(
        title: Words.changesSection,
        summary: d.summaryFor('changes') ?? (d.problem.isNotEmpty ? d.problem : d.summary),
        open: _open.contains('changes'),
        onToggle: () => _toggle('changes'),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          if (d.problem.isNotEmpty) Padding(padding: const EdgeInsets.only(bottom: 8), child: MfBanner(level: 'red', title: d.problem)),
          for (final step in d.steps)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Padding(
                  padding: const EdgeInsets.only(top: 5),
                  child: MfStatusDot(level: str(step['level']).isEmpty ? 'info' : str(step['level']), size: 7),
                ),
                const SizedBox(width: 10),
                Expanded(child: Text(str(step['text']), style: TextStyle(color: c.text, fontSize: 13, height: 1.3))),
              ]),
            ),
        ]),
      );

  // The new name.

  Widget _nameCard(MfColors c, FileDetails d) => MfFoldCard(
        title: Words.nameSection,
        summary: d.summaryFor('name') ?? d.newName,
        open: _open.contains('name'),
        onToggle: () => _toggle('name'),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          TextField(
            controller: _name,
            focusNode: _nameFocus,
            enabled: d.editable,
            autocorrect: false,
            onSubmitted: (_) => _rename(d),
          ),
          if (d.target.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 8), child: Muted(d.target, size: 11.5)),
          const SizedBox(height: 10),
          MfButton(label: Words.saveName, icon: 'rename', onPressed: d.editable ? () => _rename(d) : null),
        ]),
      );

  Future<void> _rename(FileDetails d) async {
    final name = _name.text.trim();
    if (name == d.newName) return;
    _nameFocus.unfocus();
    await _do('file_rename', {'filename': name});
  }

  // Metadata.

  /// The fields as a two-column table: only those that change until Show every field, with what the file has now
  /// under a value that replaces it. Long values show two lines until tapped.
  Widget _metadata(MfColors c, FileDetails d) {
    final changed = [for (final f in d.fields) if (flag(f['changed'])) f];
    final shown = _allFields || changed.isEmpty ? d.fields : changed;
    return MfFoldCard(
      title: Words.metadataSection,
      summary: d.summaryFor('metadata') ?? Words.fieldChanges(changed.length, d.fields.length),
      open: _open.contains('metadata'),
      onToggle: () => _toggle('metadata'),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        for (final (i, field) in shown.indexed) ...[
          if (i > 0) Divider(height: 1, color: c.line),
          _fieldRow(c, field),
        ],
        if (changed.isNotEmpty && changed.length < d.fields.length)
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton(
              onPressed: () => setState(() => _allFields = !_allFields),
              child: Text(_allFields ? Words.showChanges : '${Words.showAllFields} (${d.fields.length})'),
            ),
          ),
      ]),
    );
  }

  Widget _fieldRow(MfColors c, Map<String, dynamic> field) {
    final key = str(field['key']);
    final value = str(field['value']).isNotEmpty ? str(field['value']) : str(field['existing']);
    final existing = str(field['existing']);
    final changed = flag(field['changed']);
    final locked = flag(field['locked']);
    final open = _expandedFields.contains(key);
    return InkWell(
      onTap: () => setState(() => open ? _expandedFields.remove(key) : _expandedFields.add(key)),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 9),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          SizedBox(
            width: 104,
            child: Padding(
              padding: const EdgeInsets.only(right: 10, top: 1),
              child: Text(str(field['label']), style: TextStyle(color: c.muted, fontSize: 12, fontWeight: FontWeight.w600)),
            ),
          ),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(value,
                  maxLines: open ? null : 2,
                  overflow: open ? null : TextOverflow.ellipsis,
                  style: TextStyle(color: changed ? c.text : c.muted, fontSize: 13, height: 1.3)),
              if (changed && existing.isNotEmpty && existing != value)
                Padding(
                  padding: const EdgeInsets.only(top: 3),
                  child: Text('${Words.was}: $existing',
                      maxLines: open ? null : 1,
                      overflow: open ? null : TextOverflow.ellipsis,
                      style: TextStyle(color: c.muted, fontSize: 11.5)),
                ),
            ]),
          ),
          if (changed) Padding(padding: const EdgeInsets.only(left: 8, top: 5), child: MfStatusDot(level: 'accent', size: 7)),
          if (locked) Padding(padding: const EdgeInsets.only(left: 8), child: Muted(Words.keptShort, size: 11)),
        ]),
      ),
    );
  }

  // Artwork.

  Widget _artwork(MfColors c, FileDetails d) {
    final art = d.artwork;
    final image = str(art['image']);
    final choices = [
      if (flag(art['hasNew']) || str(art['choice']) == 'auto') ('auto', Words.artworkMatch),
      if (str(art['choice']) == 'custom') ('custom', Words.artworkChosen),
      if (flag(art['hasExisting'])) ('keep', Words.artworkOwn),
      ('remove', Words.artworkNone),
    ];
    final chosen = flag(art['locked']) ? 'keep' : str(art['choice']);
    final chosenLabel = choices.firstWhere((choice) => choice.$1 == chosen, orElse: () => ('', '')).$2;
    final options = d.artworkChoices;
    final error = str(d.artworkOptions['error']);
    // Episode stills are wide and posters tall: the options share the shape of the first one.
    final first = options.isEmpty ? null : options.first;
    final ratio = first != null && whole(first['width']) > 0 && whole(first['height']) > 0
        ? whole(first['width']) / whole(first['height'])
        : (d.kind == 'tv' ? 16 / 9 : 2 / 3);
    return MfFoldCard(
      title: Words.artworkSection,
      summary: d.summaryFor('artwork') ?? [chosenLabel, str(art['source'])].where((part) => part.isNotEmpty).join(' · '),
      open: _open.contains('artwork'),
      onToggle: () => _toggle('artwork'),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        // The image at its own shape: wide stills across the card, posters up to the height given.
        Center(
          child: image.startsWith('data:image/')
              ? ClipRRect(
                  borderRadius: BorderRadius.circular(MfRadius.control),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxHeight: 240),
                    child: Image.memory(base64Decode(image.substring(image.indexOf(',') + 1)), fit: BoxFit.contain, gaplessPlayback: true),
                  ),
                )
              : Container(
                  width: double.infinity,
                  height: 120,
                  decoration: BoxDecoration(color: c.sunken, borderRadius: BorderRadius.circular(MfRadius.control), border: Border.all(color: c.border)),
                  child: Center(child: MfIcon('image', color: c.muted, size: 28)),
                ),
        ),
        const SizedBox(height: 10),
        for (final (choice, label) in choices)
          _Option(label: label, chosen: chosen == choice, onTap: d.editable ? () => _do('file_artwork', {'choice': choice}) : null),
        const SizedBox(height: 8),
        ActionGrid(others: [
          MfButton(
            label: Words.otherArtwork,
            icon: 'image',
            dense: true,
            onPressed: d.editable && d.matched && !d.loadingArtwork ? () => _do('file_artwork_options') : null,
          ),
          if (d.canGrabFrame)
            MfButton(
              label: Words.grabFrame,
              icon: 'camera',
              tip: Words.grabFrameTip,
              dense: true,
              onPressed: d.editable && !d.grabbingFrame && !flag(art['locked']) ? () => _grabFrame(d) : null,
            ),
        ]),
        if (d.grabbingFrame) ...[const SizedBox(height: 10), Muted(Words.takingFrame), const SizedBox(height: 6), const LinearProgressIndicator(minHeight: 3)],
        if (!d.grabbingFrame && str(d.frame['error']).isNotEmpty)
          Padding(padding: const EdgeInsets.only(top: 10), child: MfBanner(level: 'orange', title: str(d.frame['error']))),
        if (d.loadingArtwork) const Padding(padding: EdgeInsets.only(top: 10), child: LinearProgressIndicator(minHeight: 3)),
        if (!d.loadingArtwork && error.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 10), child: MfBanner(level: 'orange', title: error)),
        if (options.isNotEmpty) ...[
          const SizedBox(height: 10),
          GridView.count(
            crossAxisCount: ratio > 1 ? 2 : 3,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 8,
            crossAxisSpacing: 8,
            childAspectRatio: ratio,
            children: [
              for (final option in options)
                Semantics(
                  button: true,
                  label: '${str(option['source'])} ${whole(option['width'])} × ${whole(option['height'])}',
                  child: InkWell(
                    borderRadius: BorderRadius.circular(MfRadius.control),
                    onTap: d.editable ? () => _do('file_artwork', {'option': whole(option['index'])}) : null,
                    child: Container(
                      decoration: BoxDecoration(color: c.sunken, borderRadius: BorderRadius.circular(MfRadius.control), border: Border.all(color: c.border)),
                      clipBehavior: Clip.antiAlias,
                      child: str(option['thumbnail']).isEmpty
                          ? Center(child: Muted('${whole(option['width'])}×${whole(option['height'])}', size: 11))
                          : Image.network(str(option['thumbnail']), fit: BoxFit.cover,
                              errorBuilder: (_, _, _) => Center(child: MfIcon('image', color: c.muted, size: 22))),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ]),
    );
  }

  Future<void> _grabFrame(FileDetails d) async {
    final used = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => ChangeNotifierProvider.value(value: _connection, child: FramePage(itemId: widget.itemId, name: d.name)),
      ),
    );
    if (used == true) await _load();
  }

  // Media server artwork, as the Artwork tab's Save switches.

  Widget _serverArt(MfColors c, FileDetails d) => MfFoldCard(
        title: Words.serverArtSection,
        summary: d.summaryFor('serverArt') ?? Words.serverArtSaved(d.serverArt.where((entry) => flag(entry['on'])).length, d.serverArt.length),
        open: _open.contains('serverArt'),
        onToggle: () => _toggle('serverArt'),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Muted(Words.serverArtHint),
          const SizedBox(height: 6),
          for (final entry in d.serverArt)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(children: [
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(str(entry['name']), style: TextStyle(color: c.text, fontSize: 13)),
                    Muted([str(entry['where']), str(entry['servers'])].where((part) => part.isNotEmpty).join(' · '), size: 11, maxLines: 1),
                  ]),
                ),
                MfSwitch(
                  value: flag(entry['on']),
                  onChanged: d.editable ? (on) => _do('server_art', {'kind': str(entry['key']), 'on': on}) : null,
                ),
              ]),
            ),
        ]),
      );

  // Subtitles.

  Widget _subtitles(MfColors c, FileDetails d) => MfFoldCard(
        title: Words.subtitlesSection,
        summary: d.summaryFor('subtitles') ?? Words.subtitleCount(d.subtitles.length),
        open: _open.contains('subtitles'),
        onToggle: () => _toggle('subtitles'),
        child: d.subtitles.isEmpty
            ? Muted(Words.noSubtitles)
            : Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                for (final sub in d.subtitles) _SubtitleRow(key: ValueKey(str(sub['path'])), sub: sub, editable: d.editable, change: _do),
              ]),
      );
}

class _SubtitleRow extends StatefulWidget {
  const _SubtitleRow({super.key, required this.sub, required this.editable, required this.change});
  final Map<String, dynamic> sub;
  final bool editable;
  final Future<ActionResult> Function(String action, [Map<String, Object?> values]) change;

  @override
  State<_SubtitleRow> createState() => _SubtitleRowState();
}

class _SubtitleRowState extends State<_SubtitleRow> {
  late final TextEditingController _language = TextEditingController(text: str(widget.sub['language']));
  final FocusNode _focus = FocusNode();

  @override
  void didUpdateWidget(_SubtitleRow old) {
    super.didUpdateWidget(old);
    if (!_focus.hasFocus && _language.text != str(widget.sub['language'])) _language.text = str(widget.sub['language']);
  }

  @override
  void dispose() {
    _language.dispose();
    _focus.dispose();
    super.dispose();
  }

  Future<void> _set(Map<String, Object?> values) => widget.change('file_subtitle', {'subtitle': str(widget.sub['path']), ...values});

  @override
  Widget build(BuildContext context) {
    final c = context.mf;
    final sub = widget.sub;
    final issues = sub['issues'] is List ? (sub['issues'] as List).whereType<Map>().toList() : const [];
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Padding(padding: const EdgeInsets.only(top: 5), child: MfStatusDot(level: str(sub['level']))),
          const SizedBox(width: 10),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(str(sub['newName']).isNotEmpty ? str(sub['newName']) : str(sub['name']),
                  style: TextStyle(color: c.text, fontSize: 13, fontWeight: FontWeight.w600)),
              if (str(sub['newName']).isNotEmpty && str(sub['newName']) != str(sub['name'])) Muted(str(sub['name']), size: 11),
              if (str(sub['message']).isNotEmpty) Padding(padding: const EdgeInsets.only(top: 2), child: Muted(str(sub['message']))),
              for (final issue in issues) Muted('• ${str(issue['text'])}', size: 11.5),
            ]),
          ),
        ]),
        const SizedBox(height: 8),
        Row(children: [
          SizedBox(
            width: 86,
            child: TextField(
              controller: _language,
              focusNode: _focus,
              enabled: widget.editable,
              autocorrect: false,
              textCapitalization: TextCapitalization.none,
              decoration: const InputDecoration(hintText: Words.language),
              onSubmitted: (value) => _set({'language': value.trim().toLowerCase()}),
            ),
          ),
          const Spacer(),
          Text(Words.captions, style: TextStyle(color: c.text, fontSize: 12)),
          MfSwitch(value: flag(sub['captions']), onChanged: widget.editable ? (v) => _set({'captions': v}) : null),
          const SizedBox(width: 6),
          Text(Words.forced, style: TextStyle(color: c.text, fontSize: 12)),
          MfSwitch(value: flag(sub['forced']), onChanged: widget.editable ? (v) => _set({'forced': v}) : null),
        ]),
      ]),
    );
  }
}

/// One of a few choices, as a row with a ring that fills when it is the one chosen.
class _Option extends StatelessWidget {
  const _Option({required this.label, required this.chosen, required this.onTap});
  final String label;
  final bool chosen;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.mf;
    return Semantics(
      button: true,
      selected: chosen,
      label: label,
      excludeSemantics: true,
      child: InkWell(
        borderRadius: BorderRadius.circular(MfRadius.control),
        onTap: onTap,
        child: Opacity(
          opacity: onTap == null ? 0.48 : 1,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 40),
            child: Row(children: [
              Container(
                width: 18,
                height: 18,
                decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: chosen ? c.accent : c.border, width: 2)),
                alignment: Alignment.center,
                child: chosen ? Container(width: 8, height: 8, decoration: BoxDecoration(color: c.accent, shape: BoxShape.circle)) : null,
              ),
              const SizedBox(width: 10),
              Expanded(child: Text(label, style: TextStyle(color: c.text, fontSize: 13))),
            ]),
          ),
        ),
      ),
    );
  }
}
