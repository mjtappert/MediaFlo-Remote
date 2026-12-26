import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../data/computer.dart';
import 'models.dart';

/// The version of the remote API this app speaks (`API` in mediaflo/remote.py).
const supportedApi = 1;

enum RemoteErrorKind { wrongCode, tooManyAttempts, unreachable, notFound, timeout, otherVersion, server }

/// Why MediaFlo on another computer could not be reached or would not answer. [message] is fit to show the user.
class RemoteException implements Exception {
  RemoteException(this.kind, this.message);
  final RemoteErrorKind kind;
  final String message;

  /// Whether trying again with the same settings cannot help.
  bool get needsFixing => kind == RemoteErrorKind.wrongCode || kind == RemoteErrorKind.otherVersion;

  @override
  String toString() => message;
}

/// Talks to one MediaFlo over plain HTTP, which Tailscale encrypts. Every request carries the pairing code.
class RemoteApi {
  RemoteApi(this.computer, {http.Client? client, this.timeout = const Duration(seconds: 10)}) : _client = client ?? http.Client();

  final Computer computer;
  final Duration timeout;
  final http.Client _client;

  Uri _uri(String path) {
    var host = computer.address;
    if (host.contains(':') && !host.startsWith('[')) host = '[$host]';
    return Uri.parse('http://$host:${computer.port}$path');
  }

  Map<String, String> get _headers => {
        'Authorization': 'Bearer ${cleanCode(computer.code)}',
        'Content-Type': 'application/json',
      };

  Future<RemoteState> fetchState() async {
    final response = await _send(() => _client.get(_uri('/api/v1/state'), headers: _headers));
    final body = _decode(response);
    _throwForStatus(response.statusCode, body);
    if (response.statusCode != 200 || body == null) {
      throw RemoteException(RemoteErrorKind.server, '${computer.name} did not answer.');
    }
    final state = RemoteState.fromJson(body);
    if (state.api != supportedApi) {
      throw RemoteException(RemoteErrorKind.otherVersion,
          '${computer.name} runs a different version of MediaFlo. Update MediaFlo and this app.');
    }
    return state;
  }

  /// Runs an action. A refusal (HTTP 409) is an [ActionResult] with `ok` false; only failing to reach the computer throws.
  Future<ActionResult> send(String action, [Map<String, Object?> values = const {}]) async {
    final response = await _send(() => _client.post(
          _uri('/api/v1/action'),
          headers: _headers,
          body: jsonEncode({'action': action, ...values}),
        ));
    final body = _decode(response);
    _throwForStatus(response.statusCode, body);
    if (body == null) throw RemoteException(RemoteErrorKind.server, '${computer.name} did not answer.');
    final listing = body['listing'];
    return ActionResult(
      ok: body['ok'] == true && response.statusCode == 200,
      message: '${body['message'] ?? ''}',
      listing: listing is Map ? Listing.fromJson(Map<String, dynamic>.from(listing)) : null,
      data: body,
    );
  }

  /// The folders and files in [path] on the other computer, for choosing them. An empty path starts at its home folder.
  Future<Listing> browse(String path, {List<String> extensions = const []}) async {
    final result = await send('browse', {'path': path, 'extensions': extensions});
    final listing = result.listing;
    if (!result.ok || listing == null) {
      throw RemoteException(RemoteErrorKind.server, result.message.isEmpty ? '${computer.name} did not answer.' : result.message);
    }
    return listing;
  }

  void close() => _client.close();

  Future<http.Response> _send(Future<http.Response> Function() request) async {
    final name = computer.name;
    try {
      return await request().timeout(timeout);
    } on TimeoutException {
      throw RemoteException(
          RemoteErrorKind.timeout,
          '$name did not answer on port ${computer.port}. Check that Remote access is turned on there, that Tailscale is '
          'connected on both devices and, on Windows, that Allow through Windows Firewall is chosen in MediaFlo\'s '
          'Settings → Remote access.');
    } on SocketException catch (e) {
      final lookup = e.message.toLowerCase().contains('host lookup') || (e.osError?.message.toLowerCase().contains('host lookup') ?? false);
      if (lookup) {
        throw RemoteException(RemoteErrorKind.notFound,
            '$name could not be found. Check its Tailscale name, and that Tailscale is connected on this device and on that computer.');
      }
      throw RemoteException(RemoteErrorKind.unreachable,
          '$name is not accepting connections. Check that MediaFlo is running there with Remote access turned on in its '
          'Settings, and that Tailscale is connected on this device.');
    } on http.ClientException catch (e) {
      throw RemoteException(RemoteErrorKind.unreachable, e.message.isEmpty ? '$name did not answer.' : e.message);
    }
  }

  Map<String, dynamic>? _decode(http.Response response) {
    if (response.bodyBytes.isEmpty) return null;
    try {
      final data = jsonDecode(utf8.decode(response.bodyBytes));
      return data is Map ? Map<String, dynamic>.from(data) : null;
    } on FormatException {
      return null;
    }
  }

  void _throwForStatus(int status, Map<String, dynamic>? body) {
    final name = computer.name;
    if (status == 401) {
      throw RemoteException(RemoteErrorKind.wrongCode,
          'The pairing code for $name does not match. Copy it again from Settings → Remote access on that computer.');
    }
    if (status == 429) {
      throw RemoteException(RemoteErrorKind.tooManyAttempts,
          '$name has had too many wrong pairing codes. Wait a few minutes and try again.');
    }
    if (status != 200 && status != 409) {
      final error = body?['error'];
      throw RemoteException(RemoteErrorKind.server, error is String && error.isNotEmpty ? error : '$name did not answer (HTTP $status).');
    }
  }
}
