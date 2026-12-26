import 'dart:convert';

/// The default port MediaFlo's remote access listens on.
const defaultPort = 47823;

/// A pairing code as the server compares it: capitals and digits only, without dashes or spaces.
String cleanCode(String code) => code.toUpperCase().replaceAll(RegExp(r'[^A-Z0-9]'), '');

/// Another MediaFlo this app controls.
class Computer {
  const Computer({required this.id, required this.name, required this.address, required this.port, required this.code});

  final String id;
  final String name;

  /// A Tailscale name such as `media-server`, or a `100.x` address.
  final String address;
  final int port;
  final String code;

  Computer copyWith({String? name, String? address, int? port, String? code}) => Computer(
        id: id,
        name: name ?? this.name,
        address: address ?? this.address,
        port: port ?? this.port,
        code: code ?? this.code,
      );

  Map<String, dynamic> toJson() => {'id': id, 'name': name, 'address': address, 'port': port, 'code': code};

  static Computer? fromJson(Object? json) {
    if (json is! Map) return null;
    final address = '${json['address'] ?? ''}'.trim();
    final id = '${json['id'] ?? ''}';
    if (address.isEmpty || id.isEmpty) return null;
    final port = json['port'];
    final name = '${json['name'] ?? ''}'.trim();
    return Computer(
      id: id,
      name: name.isEmpty ? address : name,
      address: address,
      port: port is int && port >= 1 && port <= 65535 ? port : defaultPort,
      code: '${json['code'] ?? ''}',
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
