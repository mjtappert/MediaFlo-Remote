import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../data/computer.dart';
import '../data/computer_store.dart';
import '../state/connection.dart';
import '../theme/mf_colors.dart';
import '../theme/mf_icon.dart';
import '../theme/widgets.dart';
import 'add_computer_page.dart';
import 'app_settings_sheet.dart';
import 'common.dart';
import 'remote_view.dart';
import 'words.dart';

/// The app's one screen: the header, a chip for each computer, and the selected computer's tabs.
class HomePage extends StatelessWidget {
  const HomePage({super.key, this.connectionFor});

  /// Makes the connection for a computer; tests supply their own so no network is used.
  final RemoteConnection Function(Computer computer)? connectionFor;

  @override
  Widget build(BuildContext context) {
    final c = context.mf;
    final store = context.watch<ComputerStore>();
    final selected = store.selected;
    return Scaffold(
      body: SafeArea(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 12, 0),
            child: Row(children: [
              MfIcon('remote', color: c.accent, size: 22),
              const SizedBox(width: 12),
              Expanded(
                child: Semantics(
                  header: true,
                  child: Text(Words.title, style: TextStyle(color: c.text, fontSize: 20, fontWeight: FontWeight.w700)),
                ),
              ),
              MfButton(icon: 'settings', tip: Words.appSettings, onPressed: () => showAppSettings(context)),
            ]),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Expanded(
                child: Wrap(spacing: 6, runSpacing: 6, children: [
                  for (final computer in store.computers)
                    MfChip(computer.name, selected: computer.id == selected?.id, onTap: () => store.select(computer.id)),
                ]),
              ),
              const SizedBox(width: 8),
              MfButton(icon: 'add', tip: Words.add, onPressed: () => _add(context)),
            ]),
          ),
          const SizedBox(height: 14),
          Expanded(
            child: selected == null
                ? EmptyState(
                    icon: 'server',
                    title: Words.noComputerTitle,
                    detail: Words.noComputerHint,
                    action: MfButton(label: Words.add, icon: 'add', primary: true, onPressed: () => _add(context)),
                  )
                : RemoteView(
                    key: ValueKey('${selected.id}|${selected.address}|${selected.port}|${selected.code}'),
                    computer: selected,
                    connection: connectionFor?.call(selected),
                  ),
          ),
        ]),
      ),
    );
  }

  void _add(BuildContext context) => Navigator.push(context, MaterialPageRoute(builder: (_) => const AddComputerPage()));
}
