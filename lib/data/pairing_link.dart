import 'computer.dart';

/// What MediaFlo's pairing QR code carries: `mediaflo://pair?name=media-server&host=100.64.0.7&port=47823&code=K7QM-2HXP-9RTD-4WVA`,
/// and with local network access on, `&lan=192.168.1.20&fp=<its certificate's SHA-256 fingerprint>`. [host] may be
/// empty when the computer has only a local address.
class PairingLink {
  const PairingLink({required this.name, required this.host, required this.port, required this.code, this.lan = '', this.fingerprint = ''});

  final String name;
  final String host;
  final int port;
  final String code;
  final String lan;
  final String fingerprint;

  /// The link's details, or null when [text] is not a MediaFlo pairing link.
  static PairingLink? parse(String text) {
    final uri = Uri.tryParse(text.trim());
    if (uri == null || uri.scheme != 'mediaflo' || uri.host != 'pair') return null;
    final q = uri.queryParameters;
    final host = (q['host'] ?? '').trim();
    final print = (q['fp'] ?? '').trim().toLowerCase();
    final fingerprint = RegExp(r'^[0-9a-f]{64}$').hasMatch(print) ? print : '';
    final lan = fingerprint.isEmpty ? '' : (q['lan'] ?? '').trim();
    final code = q['code'] ?? '';
    if ((host.isEmpty && lan.isEmpty) || cleanCode(code).isEmpty) return null;
    final port = int.tryParse(q['port'] ?? '');
    return PairingLink(
      name: (q['name'] ?? '').trim(),
      host: host,
      port: port != null && port >= 1 && port <= 65535 ? port : defaultPort,
      code: code,
      lan: lan,
      fingerprint: fingerprint,
    );
  }
}
