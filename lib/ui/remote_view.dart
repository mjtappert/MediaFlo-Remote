import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../api/remote_api.dart';
import '../data/computer.dart';
import '../data/computer_store.dart';
import '../state/app_prefs.dart';
import '../state/connection.dart';
import '../state/notifier.dart';
import '../theme/mf_colors.dart';
import '../theme/mf_icon.dart';
import '../theme/mf_theme.dart';
import '../theme/widgets.dart';
import 'add_computer_page.dart';
import 'automation_tab.dart';
import 'common.dart';
import 'files_tab.dart';
import 'plugins_tab.dart';
import 'words.dart';

/// One computer, as the desktop's Remote MediaFlo shows it: what the last action said, who the computer is and whether
/// it answers, then its Automation, File queue and Plugins. Asks for its state while the app is in front.
class RemoteView extends StatefulWidget {
  const RemoteView({super.key, required this.computer, this.connection});
  final Computer computer;

  /// A ready connection, for tests. Otherwise one is made for [computer].
  final RemoteConnection? connection;

  @override
  State<RemoteView> createState() => _RemoteViewState();
}

class _RemoteViewState extends State<RemoteView> with WidgetsBindingObserver {
  late final RemoteConnection _connection = widget.connection ??
      RemoteConnection(widget.computer, api: RemoteApi(widget.computer, onPinned: _pinned));

  /// Keeps a local network computer's certificate once it has shown it knows the pairing code.
  void _pinned(String fingerprint) {
    final store = context.read<ComputerStore>();
    for (final computer in store.computers) {
      if (computer.id == widget.computer.id) store.update(computer.copyWith(fingerprint: fingerprint));
    }
  }
  int _tab = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _connection.addListener(_seen);
    if (widget.connection == null) _connection.start();
  }

  /// What was seen there last time, read before the first answer replaces it; and what is new since, shown once.
  late final Future<Snapshot?> _before = context.read<AppPrefs>().lastSnapshot(widget.computer.id);
  bool _compared = false;
  List<Note> _since = const [];

  /// Keeps when the computer last answered, for the computer menu, and what it showed, for what is new next time.
  Future<void> _seen() async {
    final when = _connection.lastSeen;
    final state = _connection.state;
    if (when == null || state == null || !mounted) return;
    final prefs = context.read<AppPrefs>();
    prefs.noteSeen(widget.computer.id, when);
    prefs.noteComputerTheme(widget.computer.id, state.theme, state.palette);
    if (!_compared) {
      _compared = true;
      final since = whatsNew(widget.computer.name, await _before, state);
      if (mounted && since.isNotEmpty) setState(() => _since = since);
    }
    if (mounted) prefs.noteState(widget.computer.id, state);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (widget.connection != null) return;
    if (state == AppLifecycleState.resumed) {
      _connection.start();
    } else {
      _connection.stop();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _connection.removeListener(_seen);
    _connection.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider.value(
      value: _connection,
      child: Consumer<RemoteConnection>(builder: (context, connection, _) {
        final state = connection.state;
        final notice = connection.notice;
        return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          if (notice != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
              child: Semantics(
                liveRegion: true,
                child: GestureDetector(onTap: connection.dismissNotice, child: MfBanner(level: notice.level, title: notice.message)),
              ),
            ),
          // What happened there since this phone last looked, until tapped away.
          if (_since.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
              child: GestureDetector(
                key: const Key('sinceLastLook'),
                onTap: () => setState(() => _since = const []),
                child: MfBanner(level: 'accent', title: Words.sinceLastLook, detail: _since.map((note) => note.body).join('\n')),
              ),
            ),
          Padding(padding: const EdgeInsets.symmetric(horizontal: 16), child: _Header(computer: widget.computer, connection: connection)),
          if (state == null)
            Expanded(child: _NotConnected(connection: connection))
          else ...[
            const SizedBox(height: 12),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: MfTabStrip(
                tabs: [
                  const MfTab(Words.automation),
                  MfTab(Words.files, count: state.items.isEmpty ? null : state.items.length),
                  MfTab(Words.plugins, count: state.panels.isEmpty ? null : state.panels.length),
                ],
                index: _tab,
                onChanged: (i) => setState(() => _tab = i),
              ),
            ),
            const SizedBox(height: 4),
            Expanded(child: IndexedStack(index: _tab, children: const [AutomationTab(), FilesTab(), PluginsTab()])),
          ],
        ]);
      }),
    );
  }
}

/// Until it answers: connecting, or why it cannot.
class _NotConnected extends StatelessWidget {
  const _NotConnected({required this.connection});
  final RemoteConnection connection;

  @override
  Widget build(BuildContext context) {
    final error = connection.error;
    final computer = connection.computer;
    return EmptyState(
      icon: 'warning',
      busy: error == null,
      title: error == null ? Words.connecting : Words.notConnected,
      detail: error == null ? where(connection) : error.message,
      action: error == null
          ? null
          : ButtonRow(children: [
              MfButton(label: Words.tryAgain, primary: true, onPressed: () {
                connection.start();
                connection.refresh();
              }),
              MfButton(label: Words.edit, icon: 'edit', onPressed: () => editComputer(context, computer)),
            ]),
    );
  }
}

/// Where the computer is being reached: its address and port, and whether that is the local network or Tailscale.
String where(RemoteConnection connection) {
  final api = connection.api;
  return '${api.host}:${connection.computer.port} · ${api.local ? Words.viaLocal : Words.viaTailscale}';
}

/// A computer's addresses, the local one first, as the computer menu lists them.
String addresses(Computer computer) => '${computer.routes.join(' · ')} : ${computer.port}';

void editComputer(BuildContext context, Computer computer) =>
    Navigator.push(context, MaterialPageRoute(builder: (_) => AddComputerPage(existing: computer)));

/// Who the computer is and whether it answers, with Refresh and the computer's menu. Tapping its name opens the list
/// of computers, so switching between them takes one line instead of a row of chips.
class _Header extends StatelessWidget {
  const _Header({required this.computer, required this.connection});
  final Computer computer;
  final RemoteConnection connection;

  @override
  Widget build(BuildContext context) {
    final c = context.mf;
    final state = connection.state;
    final error = connection.error;
    final String subtitle;
    final seen = connection.lastSeen;
    if (connection.stale) {
      // The phone keeps showing the last state through a dropped connection, and says how old it is and why.
      subtitle = [if (seen != null) Words.lastSeen(seen), if (error != null) error.message].join('  ·  ');
    } else if (state != null) {
      subtitle = ['MediaFlo ${state.version}', if (state.message.isNotEmpty) state.message].join('  ·  ');
    } else {
      subtitle = where(connection);
    }
    final level = connection.stale ? 'orange' : error != null ? 'red' : state != null ? 'ready' : 'orange';
    // How it is connected, always in sight: on the local network, over Tailscale, connecting, or not answering.
    final (pill, pillIcon, pillLevel) = connection.stale
        ? (Words.connectionStale, Icons.cloud_off_outlined, 'orange')
        : state == null
            ? (Words.connectingPill, Icons.sync, 'muted')
            : connection.api.local
                ? (Words.connectionLocal, Icons.wifi, 'ready')
                : (Words.connectionTailscale, Icons.vpn_lock_outlined, 'accent');
    return Container(
      padding: const EdgeInsets.fromLTRB(4, 4, 8, 4),
      decoration: BoxDecoration(color: c.panel, borderRadius: BorderRadius.circular(12), border: Border.all(color: c.border)),
      child: Row(children: [
        Expanded(
          child: Semantics(
            button: true,
            label: '${computer.name}. $subtitle',
            hint: 'Choose another computer',
            excludeSemantics: true,
            child: InkWell(
              borderRadius: BorderRadius.circular(9),
              onTap: () => showComputerMenu(context),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(10, 8, 8, 8),
                child: Row(children: [
                  MfStatusDot(level: level, pulse: state == null && error == null, size: 10),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Row(children: [
                        Flexible(
                          child: Text(computer.name,
                              maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: c.text, fontSize: 15, fontWeight: FontWeight.w600)),
                        ),
                        const SizedBox(width: 6),
                        MfChevron(color: c.muted, size: 14),
                        const SizedBox(width: 8),
                        _ConnectionPill(key: const Key('connectionPill'), label: pill, icon: pillIcon, level: pillLevel),
                      ]),
                      const SizedBox(height: 2),
                      Text(subtitle, maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(color: c.muted, fontSize: 12)),
                    ]),
                  ),
                ]),
              ),
            ),
          ),
        ),
        const SizedBox(width: 4),
        MfButton(icon: 'refresh', tip: Words.refreshTip, onPressed: connection.refresh),
        const SizedBox(width: 6),
        PopupMenuButton<String>(
          tooltip: Words.computerMenu,
          position: PopupMenuPosition.under,
          onSelected: (value) => _menu(context, value),
          itemBuilder: (_) {
            final prefs = context.read<AppPrefs>();
            final pinned = prefs.pinned.contains(computer.id);
            return [
              _gearItem(context, 'test', 'bolt', Words.testConnection),
              _gearItem(context, 'pin', 'pin', pinned ? Words.unpinComputer : Words.pinComputer),
              // One computer's colors for every computer, so the app doesn't change colors on switching computers;
              // ticked at the right while it is the one, as the computer menu ticks the one shown.
              if (prefs.themeFromComputer)
                _gearItem(context, 'colors', 'image', Words.colorsEverywhere, checked: prefs.colorsFrom == computer.id),
              _gearItem(context, 'edit', 'edit', Words.edit),
              const PopupMenuDivider(),
              _gearItem(context, 'remove', 'trash', Words.delete, danger: true),
            ];
          },
          child: Container(
            height: 40,
            padding: const EdgeInsets.symmetric(horizontal: 9),
            decoration: BoxDecoration(borderRadius: BorderRadius.circular(MfRadius.control), border: Border.all(color: c.border)),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              MfIcon('settings', color: c.text, size: 17),
              const SizedBox(width: 4),
              MfCaret(color: c.text, size: 6),
            ]),
          ),
        ),
      ]),
    );
  }

  /// One entry in the gear menu: an icon, its name, and a tick at the right when [checked], so every entry lines up.
  PopupMenuItem<String> _gearItem(BuildContext context, String value, String icon, String label,
      {bool? checked, bool danger = false}) {
    final c = context.mf;
    final ink = danger ? c.level('red') : c.text;
    return PopupMenuItem<String>(
      value: value,
      height: 46,
      child: Semantics(
        checked: checked,
        child: Row(children: [
          MfIcon(icon, color: danger ? ink : c.muted, size: 17),
          const SizedBox(width: 12),
          Expanded(child: Text(label, style: TextStyle(color: ink, fontSize: 14))),
          if (checked != null) ...[
            const SizedBox(width: 12),
            SizedBox(width: 16, child: checked ? MfIcon('check', color: c.accent, size: 16) : null),
          ],
        ]),
      ),
    );
  }

  Future<void> _menu(BuildContext context, String value) async {
    if (value == 'test') {
      await connection.test();
    } else if (value == 'colors') {
      final prefs = context.read<AppPrefs>();
      await prefs.setColorsFrom(prefs.colorsFrom == computer.id ? '' : computer.id);
    } else if (value == 'pin') {
      final prefs = context.read<AppPrefs>();
      await prefs.setPinned(computer.id, !prefs.pinned.contains(computer.id));
    } else if (value == 'edit') {
      editComputer(context, computer);
    } else if (await confirm(context, Words.removeComputer(computer.name), title: Words.removeComputerTitle, ok: 'Remove', danger: true)) {
      if (context.mounted) await context.read<ComputerStore>().remove(computer.id);
    }
  }
}

/// The computers as a menu under the header card, as wide as the card: the chosen one ticked, then Add computer.
Future<void> showComputerMenu(BuildContext context) async {
  final c = context.mf;
  final store = context.read<ComputerStore>();
  final current = store.selected?.id;
  final choice = await showMenuBelow<String>(
    context,
    [
      // Pinned computers first, then the rest as they were added.
      for (final computer in [
        ...store.computers.where((computer) => context.read<AppPrefs>().pinned.contains(computer.id)),
        ...store.computers.where((computer) => !context.read<AppPrefs>().pinned.contains(computer.id)),
      ])
        PopupMenuItem(
          value: computer.id,
          height: 52,
          child: Row(children: [
            MfStatusDot(level: computer.id == current ? 'ready' : 'muted'),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(computer.name,
                    style: TextStyle(color: c.text, fontSize: 14, fontWeight: computer.id == current ? FontWeight.w600 : FontWeight.w400)),
                Text(addresses(computer), style: TextStyle(color: c.muted, fontSize: 11.5)),
                Text(seenLine(context, computer), style: TextStyle(color: c.muted, fontSize: 11)),
              ]),
            ),
            if (context.read<AppPrefs>().pinned.contains(computer.id)) ...[
              MfIcon('pin', color: c.muted, size: 14),
              const SizedBox(width: 6),
            ],
            if (computer.id == current) MfIcon('check', color: c.accent, size: 16),
          ]),
        ),
      const PopupMenuDivider(),
      PopupMenuItem(
        value: '',
        child: Row(children: [
          MfIcon('add', color: c.text, size: 16),
          const SizedBox(width: 12),
          Text(Words.add, style: TextStyle(color: c.text, fontSize: 14, fontWeight: FontWeight.w600)),
        ]),
      ),
    ],
  );
  if (choice == null || !context.mounted) return;
  if (choice.isEmpty) {
    Navigator.push(context, MaterialPageRoute(builder: (_) => const AddComputerPage()));
  } else {
    await store.select(choice);
  }
}


/// When a computer last answered, for its line in the computer menu.
String seenLine(BuildContext context, Computer computer) {
  final when = context.read<AppPrefs>().lastSeen(computer.id);
  return when == null ? Words.neverSeen : Words.lastSeen(when);
}

/// A small pill with how the phone reaches the computer now.
class _ConnectionPill extends StatelessWidget {
  const _ConnectionPill({super.key, required this.label, required this.icon, required this.level});
  final String label;
  final IconData icon;
  final String level;

  @override
  Widget build(BuildContext context) {
    final tone = context.mf.level(level);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: tone.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: tone.withValues(alpha: 0.4)),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(icon, size: 11, color: tone),
        const SizedBox(width: 4),
        Text(label, style: TextStyle(color: tone, fontSize: 10.5, fontWeight: FontWeight.w600)),
      ]),
    );
  }
}
