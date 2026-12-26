import '../api/models.dart';
import '../ui/words.dart';

/// One button or menu in a plugin's action bar.
class ActionEntry {
  ActionEntry({required this.menu, required this.label, required this.actions, this.more = false});

  final bool menu;
  final String label;
  final List<PanelAction> actions;

  /// The More menu holding what did not fit.
  final bool more;

  /// Set by [actionBar]: whether anything in it can be used now.
  bool enabled = false;

  PanelAction get first => actions.first;
}

/// Whether [action] works on the items chosen in the plugin's list and none are chosen.
bool needsItems(PanelAction action, bool anyChosen) => action.items && !anyChosen;

/// A plugin's actions as the desktop's Remote MediaFlo shows them (`action_bar` in mediaflo/remote_view.py): its main
/// actions as buttons; actions whose labels start with the same word, such as Rip selected titles and Rip all titles,
/// as one menu named for that word; and past [buttons] other buttons and menus, the rest in a More menu.
List<ActionEntry> actionBar(List<PanelAction> actions, {required bool anyChosen, int buttons = 3}) {
  String lead(PanelAction action) {
    final words = action.label.split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
    return words.length > 1 && !action.primary ? words.first.toLowerCase() : '';
  }

  final leads = <String, int>{};
  for (final action in actions) {
    final word = lead(action);
    if (word.isNotEmpty) leads[word] = (leads[word] ?? 0) + 1;
  }
  final entries = <ActionEntry>[];
  final menus = <String, ActionEntry>{};
  for (final action in actions) {
    final word = lead(action);
    if ((leads[word] ?? 0) > 1) {
      final menu = menus[word];
      if (menu != null) {
        menu.actions.add(action);
        continue;
      }
      final entry = ActionEntry(menu: true, label: action.label.split(RegExp(r'\s+')).first, actions: [action]);
      menus[word] = entry;
      entries.add(entry);
    } else {
      entries.add(ActionEntry(menu: false, label: action.label, actions: [action]));
    }
  }
  final shown = <ActionEntry>[];
  final rest = <PanelAction>[];
  var others = 0;
  for (final entry in entries) {
    if (!entry.menu && entry.first.primary) {
      shown.add(entry);
    } else if (others < buttons) {
      shown.add(entry);
      others++;
    } else {
      rest.addAll(entry.actions);
    }
  }
  if (rest.isNotEmpty) shown.add(ActionEntry(menu: true, label: Words.moreActions, actions: rest, more: true));
  for (final entry in shown) {
    entry.enabled = entry.actions.any((a) => a.enabled && !needsItems(a, anyChosen));
  }
  return shown;
}

/// Why a button in the bar cannot be used now, as "Label — note". Menus say so on their items instead.
List<String> actionNotes(List<ActionEntry> bar) => [
      for (final entry in bar)
        if (!entry.menu && !entry.enabled && entry.first.note.isNotEmpty) '${entry.label} — ${entry.first.note}',
    ];

/// The icon an action's button shows: a folder for choosing a folder, a plus for adding files, none otherwise.
String? actionIcon(PanelAction action) => switch (action.pick) {
      PickKind.folder => 'folder',
      PickKind.files => 'add',
      PickKind.none => null,
    };

/// Whether a look starts open: the newest one, and any still running. The user's choice wins once made.
bool lookExpanded(Map<String, bool> chosen, String key, int index, bool running) => chosen[key] ?? (index == 0 || running);
