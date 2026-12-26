import 'dart:convert';

/// The default port MediaFlo's remote access listens on.
const defaultPort = 47823;

/// A pairing code as the server compares it: capitals and digits only, without dashes or spaces.
String cleanCode(String code) => code.toUpperCase().replaceAll(RegExp(r'[^A-Z0-9]'), '');

/// Whether [host] is reached over HTTPS: a local network address or name, as `secure_host` in mediaflo/remote.py
/// says. Tailscale addresses and names use plain HTTP, which Tailscale encrypts.
bool secureHost(String host) {
  final h = host.trim().toLowerCase().replaceAll(RegExp(r'^\[|\]$'), '').replaceAll(RegExp(r'\.$'), '');
  final v4 = RegExp(r'^(\d{1,3})\.(\d{1,3})\.(\d{1,3})\.(\d{1,3})$').firstMatch(h);
  if (v4 != null) {
    final a = int.parse(v4.group(1)!), b = int.parse(v4.group(2)!);
    return a == 10 || (a == 172 && b >= 16 && b <= 31) || (a == 192 && b == 168);
  }
  if (h.contains(':')) return h.startsWith('fd') && !h.startsWith('fd7a:115c:a1e0');
  return ['.local', '.lan', '.home', '.home.arpa', '.internal'].any(h.endsWith);
}

/// Another MediaFlo this app controls.
class Computer {
  const Computer({
    required this.id,
    required this.name,
    required this.address,
    required this.port,
    required this.code,
    this.lanAddress = '',
    this.fingerprint = '',
  });

  final String id;
  final String name;

  /// A Tailscale name such as `media-server`, a `100.x` address, or a local network address such as `192.168.1.20`.
  final String address;
  final int port;
  final String code;

  /// Its address on the local network as well, tried first when there is one (MediaFlo 1.18.1 and later).
  final String lanAddress;

  /// The SHA-256 fingerprint of the certificate it answers HTTPS with on the local network, once trusted.
  final String fingerprint;

  /// Where to reach it, the local network first.
  List<String> get routes => [if (lanAddress.isNotEmpty && lanAddress != address) lanAddress, address];

  Computer copyWith({String? name, String? address, int? port, String? code, String? lanAddress, String? fingerprint}) => Computer(
        id: id,
        name: name ?? this.name,
        address: address ?? this.address,
        port: port ?? this.port,
        code: code ?? this.code,
        lanAddress: lanAddress ?? this.lanAddress,
        fingerprint: fingerprint ?? this.fingerprint,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'address': address,
        'port': port,
        'code': code,
        if (lanAddress.isNotEmpty) 'lanAddress': lanAddress,
        if (fingerprint.isNotEmpty) 'fingerprint': fingerprint,
      };

  static Computer? fromJson(Object? json) {
    if (json is! Map) return null;
    final address = '${json['address'] ?? ''}'.trim();
    final id = '${json['id'] ?? ''}';
    if (address.isEmpty || id.isEmpty) return null;
    final port = json['port'];
    final name = '${json['name'] ?? ''}'.trim();
    final print = '${json['fingerprint'] ?? ''}';
    return Computer(
      id: id,
      name: name.isEmpty ? address : name,
      address: address,
      port: port is int && port >= 1 && port <= 65535 ? port : defaultPort,
      code: '${json['code'] ?? ''}',
      lanAddress: '${json['lanAddress'] ?? ''}'.trim(),
      fingerprint: RegExp(r'^[0-9a-f]{64}$').hasMatch(print) ? print : '',
    );
  }

  static String encodeAll(List<Computer> computers) => jsonEncode([for (final c in computers) c.toJson()]);

  static List<Computer> decodeAll(String? text) {
    if (text == null || text.isEmpty) return [];
    try {
      final data = jsonDecode(text);
      if (data is! List) return [];
      return [for (final e in data) ?fromJson(e)];
    } on FormatException {
      return [];
    }
  }
}
