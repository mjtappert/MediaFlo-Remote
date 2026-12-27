import 'dart:async';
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
  bool _themeFromComputer = true;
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

  // Each computer's theme as it last said, by ID: {"theme": "light" or "dark", and its palette's keys}; kept, so the
  // colors of a computer chosen for everywhere are there while another, or none, is connected.
  Map<String, Map<String, String>> _themes = {};
  String _shownId = '';
  String _colorsFrom = '';

  /// The computer whose colors the app uses whichever computer is shown, or "" to follow each one in turn.
  String get colorsFrom => _colorsFrom;

  Map<String, String> get _source => _themes[_colorsFrom.isNotEmpty ? _colorsFrom : _shownId] ?? const {};

  /// The theme the app follows, "light" or "dark", or "" before the computer says.
  String get computerTheme => _source['theme'] ?? '';

  /// The colors the app follows, {"background", "foreground", "accent"}; empty before the computer sends them.
  Map<String, String> get computerPalette => {for (final entry in _source.entries) if (entry.key != 'theme') entry.key: entry.value};

  /// Computer [id], now shown, uses [theme] and [palette]. Kept, and saved when it changes.
  void noteComputerTheme(String id, String theme, [Map<String, String> palette = const {}]) {
    final now = {'theme': theme, ...palette};
    final changed = !mapEquals(now, _themes[id]);
    final switched = id != _shownId;
    _shownId = id;
    if (changed) {
      _themes[id] = now;
      unawaited(_storage.write('computerThemes', jsonEncode(_themes)));
    }
    if (_themeFromComputer && (changed || (switched && _colorsFrom.isEmpty))) notifyListeners();
  }

  /// Use computer [id]'s colors for every computer, or with "" follow each one shown.
  Future<void> setColorsFrom(String id) async {
    _colorsFrom = id;
    notifyListeners();
    await _storage.write('colorsFrom', id);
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
    _themeFromComputer = flag(await _storage.read('themeFromComputer'), true);
    _colorsFrom = await _storage.read('colorsFrom') ?? '';
    try {
      final themes = jsonDecode(await _storage.read('computerThemes') ?? '{}') as Map;
      _themes = {for (final entry in themes.entries) '${entry.key}': {for (final value in (entry.value as Map).entries) '${value.key}': '${value.value}'}};
    } on Object {
      _themes = {};
    }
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
