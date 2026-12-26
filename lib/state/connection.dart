import 'dart:async';

import 'package:flutter/foundation.dart';

import '../api/models.dart';
import '../api/remote_api.dart';
import '../data/computer.dart';

/// The live view of one computer: asks for its state every few seconds while the app is in front, and runs actions.
class RemoteConnection extends ChangeNotifier {
  RemoteConnection(this.computer, {RemoteApi? api, this.interval = const Duration(seconds: 3)}) : _api = api ?? RemoteApi(computer);

  final Computer computer;
  final Duration interval;
  final RemoteApi _api;

  RemoteState? _state;
  RemoteException? _error;
  bool _loading = false;
  bool _fetching = false;
  bool _disposed = false;
  Timer? _timer;

  /// The latest state, kept while a later refresh fails so the screen does not go blank.
  RemoteState? get state => _state;

  /// Why the last refresh failed; null when it worked.
  RemoteException? get error => _error;

  /// Whether the first answer is still awaited.
  bool get loading => _loading;

  bool get polling => _timer != null;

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
    try {
      final state = await _api.fetchState();
      _state = state;
      _error = null;
    } on RemoteException catch (e) {
      _error = e;
      // A wrong code or another version will not fix itself; stop asking until the user changes something.
      if (e.needsFixing) stop();
    } finally {
      _fetching = false;
      _loading = false;
      if (!_disposed) notifyListeners();
    }
  }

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

  @override
  void dispose() {
    _disposed = true;
    stop();
    _api.close();
    super.dispose();
  }
}
