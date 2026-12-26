import 'computer.dart';

/// What MediaFlo's pairing QR code carries: `mediaflo://pair?name=media-server&host=100.64.0.7&port=47823&code=K7QM-2HXP-9RTD-4WVA`.
class PairingLink {
  const PairingLink({required this.name, required this.host, required this.port, required this.code});

  final String name;
  final String host;
  final int port;
  final String code;

  /// The link's details, or null when [text] is not a MediaFlo pairing link.
  static PairingLink? parse(String text) {
    final uri = Uri.tryParse(text.trim());
    if (uri == null || uri.scheme != 'mediaflo' || uri.host != 'pair') return null;
    final q = uri.queryParameters;
    final host = (q['host'] ?? '').trim();
    final code = q['code'] ?? '';
    if (host.isEmpty || cleanCode(code).isEmpty) return null;
    final port = int.tryParse(q['port'] ?? '');
    return PairingLink(
      name: (q['name'] ?? '').trim(),
      host: host,
      port: port != null && port >= 1 && port <= 65535 ? port : defaultPort,
      code: code,
    );
  }
}
