import 'dart:convert';

import 'package:flutter/foundation.dart' show mapEquals;
import 'package:material_ui/material_ui.dart';

import '../api/models.dart';
import '../data/storage.dart';
import 'notifier.dart';

/// The app's own choices, kept on the phone: how AutomationFlo is drawn, notifications, review mode, the computers
/// pinned to the top, and whether the theme follows the computer's.
class AppPrefs extends ChangeNotifier {
  AppPrefs(this._storage);

  final Storage _storage;
  bool _flowSimplify = false;
  bool _flowHelpSeen = false;
  bool _notifications = true;
  bool _reviewMode = false;
  bool _themeFromComputer = false;
  Set<String> _pinned = {};
  Map<String, DateTime> _lastSeen = {};
  Set<String> _openCards = {'match', 'changes'};
  final Map<String, DateTime> _savedSeen = {};
  final Map<String, String> _shownState = {};

  /// AutomationFlo leaves out what is turned off.
  bool get flowSimplify => _flowSimplify;

  /// The help AutomationFlo shows the first time was read.
  bool get flowHelpSeen => _flowHelpSeen;

  /// Notifications when automation applies files, a plugin finishes or fails, or files need a look. On until turned off.
  bool get notifications => _notifications;

  /// Applying several files at once first opens each one's page, so each is looked at before it is applied.
  bool get reviewMode => _reviewMode;

  /// The app's light or dark theme follows the computer's while connected.
  bool get themeFromComputer => _themeFromComputer;

  /// The theme the computer shown uses, "light" or "dark", or "" before it says; not kept.
  String get computerTheme => _computerTheme;
  String _computerTheme = '';

  /// The colors the computer's theme is mixed from, {"background", "foreground", "accent"}; empty before it says.
  Map<String, String> get computerPalette => _computerPalette;
  Map<String, String> _computerPalette = const {};

  void noteComputerTheme(String theme, [Map<String, String> palette = const {}]) {
    if (theme == _computerTheme && mapEquals(palette, _computerPalette)) return;
    _computerTheme = theme;
    _computerPalette = palette;
    if (_themeFromComputer) notifyListeners();
  }

  /// Which cards on a file's page are open, kept between files: the match and the changes at first.
  Set<String> get openCards => Set.unmodifiable(_openCards);

  Future<void> setOpenCards(Set<String> cards) async {
    _openCards = {...cards};
    await _storage.write('openCards', _openCards.join(','));
  }

  /// When each computer last answered, by its ID.
  DateTime? lastSeen(String id) => _lastSeen[id];

  /// The IDs of the computers pinned to the top of the list.
  Set<String> get pinned => Set.unmodifiable(_pinned);

  Future<void> load() async {
    bool flag(String? value, bool fallback) => value == null ? fallback : value == 'true';
    _flowSimplify = flag(await _storage.read('flowSimplify'), false);
    _flowHelpSeen = flag(await _storage.read('flowHelpSeen'), false);
    _notifications = flag(await _storage.read('notifications'), true);
    _reviewMode = flag(await _storage.read('reviewMode'), false);
    _themeFromComputer = flag(await _storage.read('themeFromComputer'), false);
    final pinned = await _storage.read('pinned');
    _pinned = pinned == null || pinned.isEmpty ? {} : pinned.split(',').toSet();
    final cards = await _storage.read('openCards');
    if (cards != null) _openCards = cards.isEmpty ? {} : cards.split(',').toSet();
    try {
      final seen = jsonDecode(await _storage.read('lastSeen') ?? '{}') as Map;
      _lastSeen = {for (final entry in seen.entries) '${entry.key}': DateTime.tryParse('${entry.value}') ?? DateTime(2000)};
    } on FormatException {
      _lastSeen = {};
    }
    notifyListeners();
  }

  Future<void> _set(String key, bool value, void Function() apply) async {
    apply();
    notifyListeners();
    await _storage.write(key, '$value');
  }

  Future<void> setFlowSimplify(bool on) => _set('flowSimplify', on, () => _flowSimplify = on);
  Future<void> setFlowHelpSeen(bool seen) => _set('flowHelpSeen', seen, () => _flowHelpSeen = seen);
  Future<void> setNotifications(bool on) => _set('notifications', on, () => _notifications = on);
  Future<void> setReviewMode(bool on) => _set('reviewMode', on, () => _reviewMode = on);
  Future<void> setThemeFromComputer(bool on) => _set('themeFromComputer', on, () => _themeFromComputer = on);

  /// The computer [id] answered at [when]. Kept at once, and saved at most once a minute, since it answers every few seconds.
  Future<void> noteSeen(String id, DateTime when) async {
    _lastSeen[id] = when;
    final saved = _savedSeen[id];
    if (saved != null && when.difference(saved) < const Duration(minutes: 1)) return;
    _savedSeen[id] = when;
    await _storage.write('lastSeen', jsonEncode({for (final entry in _lastSeen.entries) entry.key: entry.value.toIso8601String()}));
  }

  /// What was seen of computer [id] last time, in the app or by the background check.
  Future<Snapshot?> lastSnapshot(String id) => SnapshotStore(_storage).read(id);

  /// What the app showed of computer [id], so the background check tells only what is new since (see notifier.dart).
  /// Saved only when it changes, not on every look.
  Future<void> noteState(String id, RemoteState state) async {
    final snapshot = Snapshot.of(state);
    final key = '${snapshot.toJson()}';
    if (_shownState[id] == key) return;
    _shownState[id] = key;
    await SnapshotStore(_storage).write(id, snapshot);
  }

  Future<void> setPinned(String id, bool pinned) async {
    pinned ? _pinned.add(id) : _pinned.remove(id);
    notifyListeners();
    await _storage.write('pinned', _pinned.join(','));
  }
}
