import 'dart:async';

import 'package:flutter/foundation.dart';

import '../api/models.dart';
import '../api/remote_api.dart';
import '../data/computer.dart';
import 'plugin_images.dart';

/// What the last action said. Shown above the computer until the next action, or until tapped away.
class Notice {
  Notice(this.ok, this.message);
  final bool ok;
  final String message;

  /// Done in green, refused in orange, as the desktop shows them.
  String get level => ok ? 'ready' : 'orange';
}

/// The live view of one computer: asks for its state every few seconds while the app is in front, and runs actions.
class RemoteConnection extends ChangeNotifier {
  RemoteConnection(this.computer, {RemoteApi? api, this.interval = const Duration(seconds: 3)})
      : _api = api ?? RemoteApi(computer) {
    images = PluginImageCache(_api);
  }

  final Computer computer;
  final Duration interval;
  final RemoteApi _api;

  /// Plugin posters and backdrops fetched so far, for this computer.
  late final PluginImageCache images;

  RemoteState? _state;
  RemoteException? _error;
  bool _loading = false;
  bool _fetching = false;
  bool _disposed = false;
  Timer? _timer;
  Notice? _notice;
  DateTime? _lastSeen;
  Map<String, String> _view = const {};
  final List<(String, Map<String, Object?>)> _waiting = [];

  /// What can wait for a computer that is not answering, and be sent when it does: only what leaves files as they
  /// are. Applying, removing, and renaming are never sent later, since the files may have changed by then.
  static const canWait = {'run_automation', 'pause_automation', 'look_again'};

  /// Actions kept while the computer did not answer, sent in order once it does.
  List<String> get waiting => [for (final (action, _) in _waiting) action];

  /// What the last action said; cleared by the next action or when dismissed.
  Notice? get notice => _notice;

  /// The latest state, kept while a later refresh fails so the screen does not go blank.
  RemoteState? get state => _state;

  /// Why the last refresh failed; null when it worked.
  RemoteException? get error => _error;

  /// Whether the first answer is still awaited.
  bool get loading => _loading;

  bool get polling => _timer != null;

  /// The part of the file list asked for: search, filter, and limit (see RemoteApi.fetchState).
  Map<String, String> get view => _view;

  /// Asks for another part of the file list from now on, and at once.
  Future<void> setView(Map<String, String> view) async {
    _view = {for (final entry in view.entries) if (entry.value.isNotEmpty) entry.key: entry.value};
    await refresh();
  }

  /// When the computer last answered; null until it has.
  DateTime? get lastSeen => _lastSeen;

  /// What is shown is older than a few looks: the computer has not answered since.
  bool get stale => _state != null && (_error != null || (_lastSeen != null && DateTime.now().difference(_lastSeen!) > interval * 4));

  RemoteApi get api => _api;

  /// Starts asking for state now and then every [interval].
  void start() {
    if (_disposed || _timer != null) return;
    _timer = Timer.periodic(interval, (_) => refresh());
    refresh();
  }

  /// Stops asking, as when the app goes to the background.
  void stop() {
    _timer?.cancel();
    _timer = null;
  }

  /// Asks for the latest state now. One request at a time, so a slow answer is not asked for twice.
  Future<void> refresh() async {
    if (_fetching || _disposed) return;
    _fetching = true;
    if (_state == null && _error == null) {
      _loading = true;
      notifyListeners();
    }
    var changed = true;
    try {
      final state = await _api.fetchState(_view);
      // The computer said nothing changed (304): the same state object comes back. Nothing to redraw unless this
      // answer ends a loading or an error, but it still counts as seen, so the view is not stale.
      changed = !identical(state, _state) || _error != null || _loading;
      _state = state;
      _error = null;
      _lastSeen = DateTime.now();
      if (_waiting.isNotEmpty) unawaited(_sendWaiting());
    } on RemoteException catch (e) {
      _error = e;
      // A wrong code or another version will not fix itself; stop asking until the user changes something.
      if (e.needsFixing) stop();
    } finally {
      _fetching = false;
      _loading = false;
      if (!_disposed && changed) notifyListeners();
    }
  }

  /// Tries every address again from the first, and says which answered and how quickly, or why none did.
  Future<Notice> test() async {
    _api.startOver();
    final watch = Stopwatch()..start();
    try {
      final state = await _api.fetchState();
      _state = state;
      _error = null;
      _lastSeen = DateTime.now();
      // A computer that answers again is asked now and then again, as after a wrong code was fixed.
      if (stopped) start();
      _notice = Notice(true, _api.local
          ? 'Answered on the local network in ${watch.elapsedMilliseconds} ms.'
          : 'Answered over Tailscale in ${watch.elapsedMilliseconds} ms.');
    } on RemoteException catch (e) {
      _error = e;
      _notice = Notice(false, e.message);
    }
    if (!_disposed) notifyListeners();
    return _notice!;
  }

  /// Not asking now and then, as after a wrong code or with the app in the background.
  bool get stopped => _timer == null && !_disposed;

  /// Runs an action on the computer and then refreshes. A computer that cannot be reached comes back as a refusal
  /// carrying the reason.
  Future<ActionResult> run(String action, [Map<String, Object?> values = const {}]) async {
    try {
      final result = await _api.send(action, values);
      unawaited(refresh());
      return result;
    } on RemoteException catch (e) {
      _error = e;
      if (!_disposed) notifyListeners();
      return ActionResult(ok: false, message: e.message);
    }
  }

  /// Sends what waited for the computer, now that it answers, and says what came of it.
  Future<void> _sendWaiting() async {
    final sending = [..._waiting];
    _waiting.clear();
    final said = <String>[];
    for (final (action, values) in sending) {
      final result = await run(action, values);
      if (result.message.isNotEmpty) said.add(result.message);
    }
    _notice = Notice(true, ['Sent what waited for ${computer.name}.', ...said].join(' '));
    if (!_disposed) notifyListeners();
  }

  /// Runs an action like [run] and keeps what it said as [notice]. Sending clears the last one, as on the desktop.
  /// An action that can wait (see [canWait]) is kept while the computer does not answer, and sent once it does.
  Future<ActionResult> perform(String action, [Map<String, Object?> values = const {}]) async {
    dismissNotice();
    if (canWait.contains(action) && stale && const {RemoteErrorKind.unreachable, RemoteErrorKind.timeout}.contains(_error?.kind)) {
      _waiting.removeWhere((waiting) => waiting.$1 == action);
      _waiting.add((action, values));
      _notice = Notice(true, 'Waiting for ${computer.name} to answer, then sending it.');
      if (!_disposed) notifyListeners();
      return ActionResult(ok: true, message: _notice!.message);
    }
    final result = await run(action, values);
    if (result.message.isNotEmpty) {
      _notice = Notice(result.ok, result.message);
      if (!_disposed) notifyListeners();
    }
    return result;
  }

  /// Shows [message] as the notice, as an action's answer would be.
  void tell(bool ok, String message) {
    _notice = message.isEmpty ? null : Notice(ok, message);
    if (!_disposed) notifyListeners();
  }

  void dismissNotice() {
    if (_notice == null) return;
    _notice = null;
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    stop();
    _api.close();
    super.dispose();
  }
}
