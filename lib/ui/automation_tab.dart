import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../api/models.dart';
import '../logic/action_bar.dart';
import '../state/connection.dart';
import '../theme/mf_colors.dart';
import '../theme/widgets.dart';
import 'common.dart';
import 'flow_page.dart';
import '../theme/mf_icon.dart';
import 'words.dart';

/// What automation is doing there, its buttons, and its recent looks file by file, each look folding open.
class AutomationTab extends StatefulWidget {
  const AutomationTab({super.key});

  @override
  State<AutomationTab> createState() => _AutomationTabState();
}

class _AutomationTabState extends State<AutomationTab> {
  /// Looks the user opened or closed; the rest follow [lookExpanded].
  final Map<String, bool> _expanded = {};

  @override
  Widget build(BuildContext context) {
    final connection = context.watch<RemoteConnection>();
    final state = connection.state!;
    final a = state.automation;
    final canClear = state.looks.any((look) => !look.running);
    return RefreshIndicator(
      onRefresh: connection.refresh,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          MfBanner(level: a.level.isEmpty ? 'muted' : a.level, title: a.headline, detail: a.details),
          const SizedBox(height: 10),
          ActionGrid(
            main: MfButton(label: Words.run, icon: 'play', tip: Words.runTip, primary: true, onPressed: a.canRun ? () => connection.perform('run_automation') : null),
            others: [
            MfButton(
              label: a.paused ? Words.resumeShort : Words.pauseShort,
              tip: a.paused ? Words.resumeAutomation : Words.pauseAutomation,
              dense: true,
              icon: a.paused ? 'play' : 'pause',
              onPressed: a.canPause ? () => connection.perform('pause_automation', {'paused': !a.paused}) : null,
            ),
            MfButton(label: Words.retry, icon: 'search', tip: Words.retryTip, dense: true, onPressed: a.canRun ? () => connection.perform('look_again') : null),
            MfButton(label: Words.clear, icon: 'clear', tip: Words.clearTip, dense: true, onPressed: canClear ? () => connection.perform('clear_activity') : null),
            ],
          ),
          const SizedBox(height: 10),
          // AutomationFlo: how files move there, with its plugins.
          MfCard(
            padding: 12,
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => ChangeNotifierProvider.value(value: connection, child: const FlowPage())),
            ),
            child: Row(children: [
              MfIcon('flow', color: context.mf.accent, size: 20),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(Words.flowTitle, style: TextStyle(color: context.mf.text, fontSize: 14, fontWeight: FontWeight.w600)),
                  const Muted(Words.flowTip, maxLines: 2),
                ]),
              ),
              MfChevronRight(color: context.mf.muted),
            ]),
          ),
          const SizedBox(height: 10),
          MfListPanel(
            child: state.looks.isEmpty
                ? const SizedBox(height: 220, child: EmptyState(icon: 'history', title: Words.noLooksTitle, detail: Words.noLooks))
                : Column(children: [
                    for (var i = 0; i < state.looks.length; i++) ..._look(context, connection, state.looks[i], i, a.canRun),
                  ]),
          ),
        ],
      ),
    );
  }

  List<Widget> _look(BuildContext context, RemoteConnection connection, Look look, int index, bool canRun) {
    final c = context.mf;
    final open = lookExpanded(_expanded, look.key, index, look.running);
    final label = '${look.time}  ·  ${look.summary}';
    return [
      Semantics(
        button: true,
        expanded: open,
        label: label,
        excludeSemantics: true,
        child: InkWell(
          borderRadius: BorderRadius.circular(8),
          onTap: () => setState(() => _expanded[look.key] = !open),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 44),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
              child: Row(children: [
                AnimatedRotation(
                  turns: open ? 0.25 : 0,
                  duration: const Duration(milliseconds: 120),
                  child: SizedBox(width: 14, child: Text('›', textAlign: TextAlign.center, style: TextStyle(color: c.muted, fontSize: 18))),
                ),
                const SizedBox(width: 8),
                MfStatusDot(level: look.level, pulse: look.running),
                const SizedBox(width: 8),
                Expanded(child: Text(label, style: TextStyle(color: c.text, fontSize: 13, fontWeight: FontWeight.w600))),
              ]),
            ),
          ),
        ),
      ),
      if (open)
        for (final file in look.files)
          Padding(
            padding: const EdgeInsets.fromLTRB(38, 4, 10, 10),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(file.name, style: TextStyle(color: c.text, fontSize: 13)),
                    if (file.why.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 2), child: Muted(file.why)),
                  ]),
                ),
                const SizedBox(width: 10),
                // As on the desktop, Try now sits with the file's status, for a file still waiting to settle.
                Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                  if (file.status.isNotEmpty) MfPill(file.status, level: file.level),
                  if (file.canTryNow)
                    Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: MfButton(
                        label: Words.tryNow,
                        icon: 'bolt',
                        tip: Words.tryNowTip,
                        compact: true,
                        onPressed: canRun
                            ? () async {
                                if (await confirm(context, Words.tryNowAsk(file.path), title: Words.tryNowTitle, ok: Words.tryNow)) {
                                  await connection.perform('try_now', {'path': file.path});
                                }
                              }
                            : null,
                      ),
                    ),
                ]),
              ]),
            ]),
          ),
    ];
  }
}
