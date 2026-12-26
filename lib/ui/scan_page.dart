import 'package:material_ui/material_ui.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../data/pairing_link.dart';
import '../theme/mf_colors.dart';
import '../theme/widgets.dart';

/// Reads MediaFlo's pairing QR code with the camera and returns it as a [PairingLink].
class ScanPage extends StatefulWidget {
  const ScanPage({super.key});

  @override
  State<ScanPage> createState() => _ScanPageState();
}

class _ScanPageState extends State<ScanPage> {
  final _controller = MobileScannerController(formats: const [BarcodeFormat.qrCode]);
  bool _done = false;
  String? _problem;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _detected(BarcodeCapture capture) {
    if (_done) return;
    for (final barcode in capture.barcodes) {
      final text = barcode.rawValue;
      if (text == null) continue;
      final link = PairingLink.parse(text);
      if (link != null) {
        _done = true;
        Navigator.pop(context, link);
        return;
      }
      setState(() => _problem = 'That QR code is not from MediaFlo.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.mf;
    return Scaffold(
      appBar: AppBar(title: const Text('Scan QR code')),
      body: Column(children: [
        Expanded(
          child: MobileScanner(
            controller: _controller,
            onDetect: _detected,
            errorBuilder: (context, error) => Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  error.errorCode == MobileScannerErrorCode.permissionDenied
                      ? 'Camera access is off. Allow it for MediaFlo Remote in your device settings, or paste the pairing link instead.'
                      : 'The camera could not start. Paste the pairing link instead.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: c.muted),
                ),
              ),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(16),
          child: _problem == null
              ? Text('Point the camera at the QR code in MediaFlo\'s Settings → Remote access.', style: TextStyle(color: c.muted, fontSize: 13))
              : MfBanner(level: 'bad', title: _problem!),
        ),
      ]),
    );
  }
}
