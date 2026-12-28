import 'dart:async';
import 'dart:collection';
import 'dart:convert';
import 'dart:typed_data';

import '../api/remote_api.dart';

/// Posters and backdrops of plugins (plugin_image, MediaFlo 1.19.7 and later), kept in memory by plugin, token and
/// size so scrolling does not ask again. One cache belongs to one computer's connection. At most [parallel] are asked
/// for at once; the rest wait their turn. A token names one file version, so a cached image never goes stale.
class PluginImageCache {
  PluginImageCache(this._api, {this.parallel = 4, this.capacity = 300});

  final RemoteApi _api;
  final int parallel;
  final int capacity;

  final LinkedHashMap<String, Uint8List> _done = LinkedHashMap();
  final Map<String, Future<Uint8List?>> _pending = {};
  final Queue<Completer<void>> _waiting = Queue();
  int _running = 0;

  /// How many requests went out, for tests.
  int requests = 0;

  static String _key(String plugin, String token, String size) => '$plugin\u0000$token\u0000$size';

  /// The image if it is already here.
  Uint8List? peek(String plugin, String token, {String size = 'small'}) {
    final key = _key(plugin, token, size);
    final bytes = _done.remove(key);
    if (bytes != null) _done[key] = bytes; // most recently used last
    return bytes;
  }

  /// The image's bytes, or null when the computer does not have it. Asking again for one on its way shares the request.
  Future<Uint8List?> load(String plugin, String token, {String size = 'small'}) {
    if (token.isEmpty) return Future.value();
    final have = peek(plugin, token, size: size);
    if (have != null) return Future.value(have);
    final key = _key(plugin, token, size);
    return _pending[key] ??= _fetch(plugin, token, size, key).whenComplete(() {
      _pending.remove(key);
    });
  }

  Future<Uint8List?> _fetch(String plugin, String token, String size, String key) async {
    if (_running >= parallel) {
      final turn = Completer<void>();
      _waiting.add(turn);
      await turn.future;
    } else {
      _running++;
    }
    try {
      requests++;
      final result = await _api.send('plugin_image', {'plugin': plugin, 'image': token, 'size': size});
      final uri = result.data['image'];
      if (!result.ok || uri is! String || !uri.startsWith('data:image/')) return null;
      final bytes = base64Decode(uri.substring(uri.indexOf(',') + 1));
      _done[key] = bytes;
      while (_done.length > capacity) {
        _done.remove(_done.keys.first);
      }
      return bytes;
    } on RemoteException {
      return null;
    } on FormatException {
      return null;
    } finally {
      if (_waiting.isEmpty) {
        _running--;
      } else {
        _waiting.removeFirst().complete();
      }
    }
  }
}
