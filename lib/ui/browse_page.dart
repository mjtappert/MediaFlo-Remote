import 'package:material_ui/material_ui.dart';

import '../api/models.dart';
import '../api/remote_api.dart';
import '../theme/mf_colors.dart';
import '../theme/mf_icon.dart';
import '../theme/widgets.dart';
import 'common.dart';
import 'words.dart';

/// Chooses files or folders on the other computer for a plugin action, as the desktop's picker does. Folders open
/// when tapped; their boxes choose them when the action wants a folder. Pops with the chosen paths.
class BrowsePage extends StatefulWidget {
  const BrowsePage({super.key, required this.api, required this.action, required this.places});

  final RemoteApi api;
  final PanelAction action;
  final List<Place> places;

  @override
  State<BrowsePage> createState() => _BrowsePageState();
}

class _BrowsePageState extends State<BrowsePage> {
  late final TextEditingController _path = TextEditingController(text: widget.places.isEmpty ? '' : widget.places.first.path);
  Listing? _listing;
  String _problem = '';
  bool _loading = false;
  final Set<String> _chosen = {};

  bool get _folder => widget.action.pick == PickKind.folder;

  @override
  void initState() {
    super.initState();
    _open(_path.text);
  }

  @override
  void dispose() {
    _path.dispose();
    super.dispose();
  }

  Future<void> _open(String path) async {
    setState(() {
      _loading = true;
      _problem = '';
    });
    try {
      final listing = await widget.api.browse(path, extensions: widget.action.extensions);
      if (!mounted) return;
      setState(() {
        _listing = listing;
        _path.text = listing.path;
        _chosen.clear();
        _loading = false;
      });
    } on RemoteException catch (e) {
      if (!mounted) return;
      setState(() {
        _problem = e.message;
        _loading = false;
      });
    }
  }

  void _use() {
    final listing = _listing;
    if (listing == null) return;
    final shown = [...listing.folders, ...listing.files].map((e) => e.path);
    var paths = [for (final p in shown) if (_chosen.contains(p)) p];
    if (paths.isEmpty && _folder && listing.path.isNotEmpty) paths = [listing.path];
    if (paths.isNotEmpty) Navigator.pop(context, paths);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.mf;
    final listing = _listing;
    final current = listing?.path ?? _path.text;
    final canUse = !_loading && (_chosen.isNotEmpty || (_folder && current.isNotEmpty));
    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: Row(children: [
          MfIcon(_folder ? 'folder' : 'file', color: c.accent, size: 20),
          const SizedBox(width: 10),
          Expanded(child: Text('${_folder ? Words.pickFolder : Words.pickFiles}  ·  ${widget.action.label}', overflow: TextOverflow.ellipsis)),
        ]),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            if (widget.places.isNotEmpty) ...[
              _places(context, current),
              const SizedBox(height: 10),
            ],
            Row(children: [
              MfButton(icon: 'up', tip: Words.up, onPressed: (listing?.parent.isNotEmpty ?? false) && !_loading ? () => _open(listing!.parent) : null),
              const SizedBox(width: 8),
              Expanded(
                child: TextField(
                  controller: _path,
                  autocorrect: false,
                  keyboardType: TextInputType.url,
                  textInputAction: TextInputAction.go,
                  onSubmitted: _open,
                ),
              ),
            ]),
            if (_problem.isNotEmpty) ...[const SizedBox(height: 10), MfBanner(level: 'orange', title: _problem)],
            const SizedBox(height: 10),
            Expanded(
              child: MfListPanel(
                child: listing == null || (listing.folders.isEmpty && (listing.files.isEmpty || _folder))
                    ? EmptyState(icon: 'folder', busy: _loading, title: _loading ? Words.loading : Words.emptyFolder)
                    : ListView(children: [
                        for (final f in listing.folders)
                          _row(c, f, folder: true, choosable: _folder, onTap: () => _open(f.path)),
                        if (!_folder)
                          for (final f in listing.files) _row(c, f, folder: false, choosable: true, onTap: () => _toggle(f.path)),
                      ]),
              ),
            ),
            const SizedBox(height: 10),
            Row(children: [
              Expanded(child: Muted(listing?.more == true ? Words.moreFiles : _chosen.isNotEmpty ? Words.selected(_chosen.length) : '')),
              MfButton(label: Words.cancel, onPressed: () => Navigator.pop(context)),
              const SizedBox(width: 8),
              MfButton(label: _folder && _chosen.isEmpty ? Words.useFolder : Words.useChosen, primary: true, onPressed: canUse ? _use : null),
            ]),
          ]),
        ),
      ),
    );
  }

  /// The place the folder shown is in: the one whose folder holds it most closely.
  Place? _placeOf(String path) {
    String key(String p) => p.replaceAll('\\', '/').toLowerCase().replaceAll(RegExp(r'/+$'), '');
    final shown = key(path);
    Place? best;
    for (final place in widget.places) {
      final root = key(place.path);
      if ((shown == root || shown.startsWith('$root/') || (root.endsWith(':') && shown.startsWith(root))) &&
          (best == null || root.length > key(best.path).length)) {
        best = place;
      }
    }
    return best;
  }

  Widget _places(BuildContext context, String current) {
    final c = context.mf;
    final place = _placeOf(current);
    return DropdownField(
      icon: 'folder',
      value: place?.name ?? Words.places,
      detail: place?.path ?? '',
      tip: Words.placesTip,
      onTap: (field) async {
        final chosen = await showMenuBelow<String>(field, [
          for (final p in widget.places)
            PopupMenuItem(
              value: p.path,
              height: 50,
              child: Row(children: [
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                    Text(p.name, style: TextStyle(color: c.text, fontSize: 14, fontWeight: p == place ? FontWeight.w600 : FontWeight.w400)),
                    if (p.path != p.name) Muted(p.path, size: 11.5, maxLines: 1),
                  ]),
                ),
                if (p == place) MfIcon('check', color: c.accent, size: 16),
              ]),
            ),
        ]);
        if (chosen != null) _open(chosen);
      },
    );
  }

  void _toggle(String path) => setState(() => _chosen.contains(path) ? _chosen.remove(path) : _chosen.add(path));

  Widget _row(MfColors c, BrowseEntry entry, {required bool folder, required bool choosable, required VoidCallback onTap}) {
    final chosen = _chosen.contains(entry.path);
    return Material(
      color: chosen ? c.selected : Colors.transparent,
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 46),
          child: Padding(
            padding: EdgeInsets.fromLTRB(choosable ? 2 : 12, 2, 10, 2),
            child: Row(children: [
              if (choosable) Checkbox(value: chosen, onChanged: (_) => _toggle(entry.path)),
              MfIcon(folder ? 'folder' : 'video', color: folder ? c.accent : c.muted, size: 17),
              const SizedBox(width: 10),
              Expanded(child: Text(entry.name, overflow: TextOverflow.ellipsis, style: TextStyle(color: c.text, fontSize: 13))),
              if (entry.size != null) Muted(_size(entry.size!)),
            ]),
          ),
        ),
      ),
    );
  }

  static String _size(int bytes) {
    const units = ['B', 'KB', 'MB', 'GB', 'TB'];
    var value = bytes.toDouble();
    var unit = 0;
    while (value >= 1024 && unit < units.length - 1) {
      value /= 1024;
      unit++;
    }
    return '${value >= 10 || unit == 0 ? value.toStringAsFixed(0) : value.toStringAsFixed(1)} ${units[unit]}';
  }
}
