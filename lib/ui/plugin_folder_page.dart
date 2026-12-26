import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../api/models.dart';
import '../state/connection.dart';
import '../theme/mf_colors.dart';
import '../theme/mf_icon.dart';
import '../theme/widgets.dart';
import 'common.dart';
import 'words.dart';

/// Chooses a folder only a plugin can see, such as on Courier's server, for a browsable folder setting. The plugin is
/// asked to list a folder, and what it found comes back with its panel; this page asks for that often while it lists.
/// Choosing the folder saves it as the setting, as typing it would.
class PluginFolderPage extends StatefulWidget {
  const PluginFolderPage({super.key, required this.panelId, required this.settingKey});
  final String panelId;
  final String settingKey;

  @override
  State<PluginFolderPage> createState() => _PluginFolderPageState();
}

class _PluginFolderPageState extends State<PluginFolderPage> {
  Timer? _poll;
  String _asked = '';
  String _refused = '';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _open(_setting()?.value as String? ?? ''));
  }

  @override
  void dispose() {
    _poll?.cancel();
    super.dispose();
  }

  RemoteConnection get _connection => context.read<RemoteConnection>();

  PluginPanel? _panel() => _connection.state?.panels.where((p) => p.id == widget.panelId).firstOrNull;

  PanelSetting? _setting() => _panel()?.settings.where((s) => s.key == widget.settingKey).firstOrNull;

  Future<void> _open(String path) async {
    setState(() {
      _asked = path;
      _refused = '';
    });
    final result = await _connection.run('plugin_browse', {'plugin': widget.panelId, 'key': widget.settingKey, 'path': path});
    if (!mounted) return;
    if (!result.ok) {
      setState(() => _refused = result.message.isEmpty ? '${_panel()?.name ?? 'The plugin'} could not list that folder.' : result.message);
    }
    _startPolling();
  }

  /// Asks for the plugin's state often while it is listing, and stops once it has.
  void _startPolling() {
    _poll?.cancel();
    _poll = Timer.periodic(const Duration(milliseconds: 700), (_) {
      final listing = _setting()?.listing;
      if (listing != null && !listing.loading) {
        _poll?.cancel();
        return;
      }
      _connection.refresh();
    });
  }

  Future<void> _use(String path) async {
    final result = await _connection.perform('plugin_setting', {'plugin': widget.panelId, 'key': widget.settingKey, 'value': path});
    if (mounted && result.ok) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.mf;
    context.watch<RemoteConnection>();
    final panel = _panel();
    final setting = _setting();
    final listing = setting?.listing;
    final loading = listing == null || listing.loading;
    final problem = _refused.isNotEmpty ? _refused : listing?.problem ?? '';
    final path = listing?.path.isNotEmpty == true ? listing!.path : _asked;
    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: Row(children: [
          MfIcon('folder', color: c.accent, size: 20),
          const SizedBox(width: 10),
          Expanded(child: Text(setting?.label ?? Words.pickFolder, overflow: TextOverflow.ellipsis)),
        ]),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Row(children: [
              MfButton(
                icon: 'up',
                tip: Words.up,
                onPressed: listing != null && listing.parent.isNotEmpty && !loading ? () => _open(listing.parent) : null,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  if (panel != null) Muted(panel.name, size: 11),
                  Text(path.isEmpty ? '…' : path, maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(color: c.text, fontSize: 13)),
                ]),
              ),
            ]),
            if (problem.isNotEmpty) ...[const SizedBox(height: 10), MfBanner(level: 'orange', title: problem)],
            const SizedBox(height: 10),
            Expanded(
              child: MfListPanel(
                child: listing == null || listing.folders.isEmpty
                    ? EmptyState(icon: 'folder', busy: loading && problem.isEmpty, title: loading && problem.isEmpty ? Words.loading : Words.emptyFolder)
                    : Stack(children: [
                        ListView(children: [
                          for (final folder in listing.folders)
                            Material(
                              color: Colors.transparent,
                              child: InkWell(
                                borderRadius: BorderRadius.circular(8),
                                onTap: loading ? null : () => _open(folder.path),
                                child: ConstrainedBox(
                                  constraints: const BoxConstraints(minHeight: 46),
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(horizontal: 12),
                                    child: Row(children: [
                                      MfIcon('folder', color: c.accent, size: 17),
                                      const SizedBox(width: 10),
                                      Expanded(child: Text(folder.name, overflow: TextOverflow.ellipsis, style: TextStyle(color: c.text, fontSize: 13))),
                                    ]),
                                  ),
                                ),
                              ),
                            ),
                        ]),
                        if (loading) const Positioned(top: 0, left: 0, right: 0, child: LinearProgressIndicator(minHeight: 2)),
                      ]),
              ),
            ),
            const SizedBox(height: 10),
            Row(children: [
              Expanded(child: Muted(listing?.more == true ? Words.moreFiles : '')),
              MfButton(label: Words.cancel, onPressed: () => Navigator.pop(context)),
              const SizedBox(width: 8),
              MfButton(
                label: Words.useFolder,
                primary: true,
                onPressed: listing != null && !loading && listing.path.isNotEmpty ? () => _use(listing.path) : null,
              ),
            ]),
          ]),
        ),
      ),
    );
  }
}
