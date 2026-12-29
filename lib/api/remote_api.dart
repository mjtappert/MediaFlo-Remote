import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:http/http.dart' as http;
import 'package:http/io_client.dart';

import '../data/computer.dart';
import 'models.dart';

/// The version of the remote API this app speaks (`API` in mediaflo/remote.py).
const supportedApi = 1;

enum RemoteErrorKind { wrongCode, tooManyAttempts, unreachable, notFound, timeout, otherVersion, server, untrusted }

/// Why MediaFlo on another computer could not be reached or would not answer. [message] is fit to show the user.
class RemoteException implements Exception {
  RemoteException(this.kind, this.message);
  final RemoteErrorKind kind;
  final String message;

  /// Whether trying again with the same settings cannot help.
  bool get needsFixing => kind == RemoteErrorKind.wrongCode || kind == RemoteErrorKind.otherVersion || kind == RemoteErrorKind.untrusted;

  /// Whether another address for the same computer may work where this one did not.
  bool get tryElsewhere => kind == RemoteErrorKind.unreachable || kind == RemoteErrorKind.notFound || kind == RemoteErrorKind.timeout;

  @override
  String toString() => message;
}

/// What GET /api/v1/hello proves: that whoever holds the certificate [fingerprint] knows the pairing code
/// (`hello_proof` in mediaflo/remote.py).
String helloProof(String code, String nonce, String fingerprint) =>
    Hmac(sha256, utf8.encode(cleanCode(code))).convert(utf8.encode('mediaflo-hello:$nonce:$fingerprint')).toString();

/// A certificate's SHA-256 fingerprint as lowercase hex, as the pairing link carries it.
String certificateFingerprint(X509Certificate certificate) => sha256.convert(certificate.der).toString();

/// Talks to one MediaFlo. Over Tailscale that is plain HTTP, which Tailscale encrypts; on the local network it is
/// HTTPS, trusting only the certificate the computer was paired with, or for one given by hand, the certificate it
/// proves is its own before the pairing code is sent. Every request carries the pairing code. With a local address
/// as well as a Tailscale one, the local one is tried first and whichever answers is kept.
class RemoteApi {
  RemoteApi(this.computer, {http.Client? client, this.timeout = const Duration(seconds: 10), this.onPinned})
      : _given = client,
        _fingerprint = computer.fingerprint {
    _plain = client ?? http.Client();
    _secure = client ?? _secureClient();
  }

  final Computer computer;
  final Duration timeout;

  /// Called with a computer's certificate fingerprint once it has shown it knows the pairing code, to keep it.
  final void Function(String fingerprint)? onPinned;

  final http.Client? _given;
  late http.Client _plain;
  late http.Client _secure;
  String _fingerprint;
  int _route = 0;

  // While asking hello, any certificate is accepted and remembered; the proof then says whether to trust it.
  bool _greeting = false;
  String _seen = '';
  Future<void>? _hello;

  /// The address in use: the one that answered last, or the first to try.
  String get host => computer.routes[_route % computer.routes.length];

  /// Whether [host] is the computer's local network address rather than its Tailscale one.
  bool get local => secureHost(host);

  /// Tries the computer's addresses from the first again on the next request, as Test connection does, so a local
  /// address that answers again is used rather than staying on Tailscale.
  void startOver() => _route = 0;

  /// How long an address is given before the next is tried, when there is another.
  static const _quick = Duration(seconds: 4);

  http.Client _secureClient() {
    final client = HttpClient()
      ..connectionTimeout = timeout
      ..badCertificateCallback = (certificate, host, port) {
        final print = certificateFingerprint(certificate);
        if (_greeting) {
          _seen = print;
          return true;
        }
        return _fingerprint.isNotEmpty && print == _fingerprint;
      };
    return IOClient(client);
  }

  Uri _uri(String host, String path) {
    final secure = secureHost(host);
    if (host.contains(':') && !host.startsWith('[')) host = '[$host]';
    return Uri.parse('${secure ? 'https' : 'http'}://$host:${computer.port}$path');
  }

  Map<String, String> get _headers => {
        'Authorization': 'Bearer ${cleanCode(computer.code)}',
        'Content-Type': 'application/json',
      };

  // The last answer to each state request (key: path and query) with its ETag, for If-None-Match.
  final Map<String, (String, RemoteState)> _states = {};

  /// What the computer is doing. [view] asks for part of the file list: search, filter (review, matched, or
  /// unmatched), and limit; MediaFlo before 1.19.0 ignores it and lists the first 500.
  ///
  /// MediaFlo 1.20.2 and later send an ETag and answer 304 Not Modified when it still matches. Then the very same
  /// [RemoteState] object as last time is returned (check with `identical`), unparsed. Older versions send no ETag
  /// and always answer 200, which works as before.
  Future<RemoteState> fetchState([Map<String, String> view = const {}]) async {
    final query = view.isEmpty ? '' : '?${Uri(queryParameters: view).query}';
    final key = '/api/v1/state$query';
    final known = _states[key];
    try {
      final response = await _send(
        (client, uri) => client.get(
          uri(key),
          headers: {..._headers, if (known != null) 'If-None-Match': known.$1},
        ),
      );
      if (response.statusCode == 304 && known != null) return known.$2;
      final body = _decode(response);
      _throwForStatus(response.statusCode, body);
      if (response.statusCode != 200 || body == null) {
        throw RemoteException(
          RemoteErrorKind.server,
          '${computer.name} did not answer.',
        );
      }
      final state = RemoteState.fromJson(body);
      if (state.api != supportedApi) {
        throw RemoteException(
          RemoteErrorKind.otherVersion,
          '${computer.name} runs a different version of MediaFlo. Update MediaFlo and this app.',
        );
      }
      // package:http lowercases response header names; look case-insensitively anyway.
      String? tag;
      for (final entry in response.headers.entries) {
        if (entry.key.toLowerCase() == 'etag') tag = entry.value.trim();
      }
      if (tag != null && tag.isNotEmpty) {
        _states[key] = (tag, state);
      } else {
        _states.remove(key);
      }
      return state;
    } catch (_) {
      _states.clear();
      rethrow;
    }
  }

  /// Runs an action. A refusal (HTTP 409) is an [ActionResult] with `ok` false; only failing to reach the computer throws.
  Future<ActionResult> send(String action, [Map<String, Object?> values = const {}]) async {
    final response = await _send((client, uri) => client.post(
          uri('/api/v1/action'),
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

  void close() {
    _plain.close();
    if (!identical(_secure, _plain)) _secure.close();
  }

  /// Sends a request to the address that answered last, trying the others when it cannot be reached.
  Future<http.Response> _send(Future<http.Response> Function(http.Client client, Uri Function(String path) uri) request) async {
    final routes = computer.routes;
    final failed = <(String, RemoteException)>[];
    for (var tried = 0; tried < routes.length; tried++) {
      final index = (_route + tried) % routes.length;
      final host = routes[index];
      final secure = secureHost(host);
      final wait = tried < routes.length - 1 ? _quick : timeout;
      try {
        if (secure && _fingerprint.isEmpty && _given == null) await _trust(host, wait);
        final response = await _attempt(() => request(secure ? _secure : _plain, (path) => _uri(host, path)), wait, host);
        _route = index;
        return response;
      } on RemoteException catch (e) {
        if (!e.tryElsewhere) {
          _route = index;
          rethrow;
        }
        failed.add((host, e));
      }
    }
    if (failed.length == 1) throw failed.single.$2;
    // Say what went wrong at each address, not only at the last one tried.
    throw RemoteException(failed.last.$2.kind, [
      for (final (host, e) in failed) '${secureHost(host) ? 'On the local network' : 'Over Tailscale'} ($host): ${e.message}',
    ].join('\n\n'));
  }

  /// Asks a local address to prove the certificate it shows is its own, by the pairing code, before the code is sent.
  Future<void> _trust(String host, Duration wait) => _hello ??= () async {
        try {
          final random = Random.secure();
          final nonce = List.generate(16, (_) => random.nextInt(256).toRadixString(16).padLeft(2, '0')).join();
          _greeting = true;
          _seen = '';
          final response = await _attempt(() => _secure.get(_uri(host, '/api/v1/hello?nonce=$nonce')), wait, host);
          _greeting = false;
          final body = _decode(response);
          final proof = '${body?['proof'] ?? ''}';
          if (response.statusCode == 200 && _seen.isNotEmpty && proof == helloProof(computer.code, nonce, _seen)) {
            _fingerprint = _seen;
            onPinned?.call(_seen);
            return;
          }
          // Connections made while any certificate was accepted are dropped with the client.
          _secure.close();
          _secure = _secureClient();
          throw RemoteException(
              response.statusCode == 404 ? RemoteErrorKind.otherVersion : RemoteErrorKind.untrusted,
              response.statusCode == 404
                  ? '${computer.name} runs an older MediaFlo. Update it to 1.18.1 or later to connect on the local network.'
                  : '${computer.name} could not show that it is the computer with this pairing code. Check the address and the code, '
                      'and that local network access is on in MediaFlo\'s Settings → Remote access there.');
        } finally {
          _greeting = false;
          _hello = null;
        }
      }();

  Future<http.Response> _attempt(Future<http.Response> Function() request, Duration wait, String host) async {
    final name = computer.name;
    final local = secureHost(host);
    try {
      return await request().timeout(wait);
    } on TimeoutException {
      throw RemoteException(
          RemoteErrorKind.timeout,
          local
              ? '$name did not answer at $host on port ${computer.port}. Check that this device is on the same network, that '
                  'local network access is on in MediaFlo\'s Settings → Remote access there, and that its firewall lets in port '
                  '${computer.port} from the local network: on Windows, choose Allow through Windows Firewall again after turning '
                  'it on; on Linux with ufw, run sudo ufw allow from <your network> to any port ${computer.port} proto tcp.'
              : '$name did not answer on port ${computer.port}. Check that Remote access is turned on there, that Tailscale is '
                  'connected on both devices and, on Windows, that Allow through Windows Firewall is chosen in MediaFlo\'s '
                  'Settings → Remote access.');
    } on HandshakeException {
      throw RemoteException(RemoteErrorKind.untrusted,
          '$name answered with a different certificate than before, so the pairing code was not sent. If MediaFlo was set up '
          'again there, remove the computer here and add it again.');
    } on SocketException catch (e) {
      final lookup = e.message.toLowerCase().contains('host lookup') || (e.osError?.message.toLowerCase().contains('host lookup') ?? false);
      if (lookup) {
        throw RemoteException(RemoteErrorKind.notFound,
            local
                ? '$name could not be found at $host. Check its local address, and that this device is on the same network.'
                : '$name could not be found. Check its Tailscale name, and that Tailscale is connected on this device and on that computer.');
      }
      throw RemoteException(RemoteErrorKind.unreachable,
          local
              ? '$name is not accepting connections at $host. Check that MediaFlo is running there with Remote access and local '
                  'network access turned on in its Settings.'
              : '$name is not accepting connections. Check that MediaFlo is running there with Remote access turned on in its '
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
