import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../data/computer.dart';
import '../data/computer_store.dart';
import '../data/pairing_link.dart';
import '../theme/mf_colors.dart';
import '../theme/widgets.dart';
import 'common.dart';
import 'scan_page.dart';

/// Adds a computer, or edits [existing]. A QR code or a pasted pairing link fills the fields; they can also be typed.
class AddComputerPage extends StatefulWidget {
  const AddComputerPage({super.key, this.existing});
  final Computer? existing;

  @override
  State<AddComputerPage> createState() => _AddComputerPageState();
}

class _AddComputerPageState extends State<AddComputerPage> {
  late final _name = TextEditingController(text: widget.existing?.name ?? '');
  late final _address = TextEditingController(text: widget.existing?.address ?? '');
  late final _lan = TextEditingController(text: widget.existing?.lanAddress ?? '');
  late final _port = TextEditingController(text: '${widget.existing?.port ?? defaultPort}');

  /// The certificate fingerprint a pairing link gave, or the one already trusted while the computer stays the same.
  late String _fingerprint = widget.existing?.fingerprint ?? '';
  late final _code = TextEditingController(text: widget.existing?.code ?? '');
  final _link = TextEditingController();
  String? _problem;

  @override
  void dispose() {
    for (final c in [_name, _address, _lan, _port, _code, _link]) {
      c.dispose();
    }
    super.dispose();
  }

  void _fill(PairingLink link) {
    setState(() {
      if (link.name.isNotEmpty) _name.text = link.name;
      // A computer without Tailscale has only its local address.
      _address.text = link.host.isNotEmpty ? link.host : link.lan;
      _lan.text = link.host.isNotEmpty ? link.lan : '';
      _fingerprint = link.fingerprint;
      _port.text = '${link.port}';
      _code.text = link.code;
      _problem = null;
    });
  }

  Future<void> _scan() async {
    final link = await Navigator.push<PairingLink>(context, MaterialPageRoute(builder: (_) => const ScanPage()));
    if (link != null) _fill(link);
  }

  Future<void> _paste() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    final link = PairingLink.parse(data?.text ?? '');
    if (link == null) {
      setState(() => _problem = 'The clipboard does not hold a MediaFlo pairing link.');
    } else {
      _fill(link);
    }
  }

  void _linkChanged(String text) {
    final link = PairingLink.parse(text);
    if (link != null) {
      _fill(link);
      _link.clear();
    }
  }

  Future<void> _save() async {
    var address = _address.text.trim();
    var lan = _lan.text.trim();
    if (address.isEmpty && lan.isNotEmpty) (address, lan) = (lan, '');
    final port = int.tryParse(_port.text.trim());
    if (address.isEmpty) return setState(() => _problem = 'Enter the computer\'s Tailscale name or address, or its local network address.');
    if (port == null || port < 1 || port > 65535) return setState(() => _problem = 'The port is a number from 1 to 65535.');
    if (cleanCode(_code.text).isEmpty) return setState(() => _problem = 'Enter the pairing code from MediaFlo\'s Settings → Remote access.');
    final store = context.read<ComputerStore>();
    final existing = widget.existing;
    final code = _code.text.trim();
    // A certificate stays trusted while the code it proved is the same; otherwise it proves itself again.
    final keep = existing == null || cleanCode(existing.code) == cleanCode(code);
    final fingerprint = keep ? _fingerprint : '';
    if (existing == null) {
      await store.add(name: _name.text, address: address, port: port, code: code, lanAddress: lan, fingerprint: fingerprint);
    } else {
      await store.update(existing.copyWith(
          name: _name.text.trim().isEmpty ? address : _name.text.trim(),
          address: address,
          port: port,
          code: code,
          lanAddress: lan,
          fingerprint: fingerprint));
    }
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.mf;
    return Scaffold(
      appBar: AppBar(title: Text(widget.existing == null ? 'Add computer' : 'Edit computer')),
      body: SafeArea(
        child: ListView(padding: const EdgeInsets.all(16), children: [
          MfCard(
            title: 'Pair with a code',
            description: 'In MediaFlo on the other computer, open Settings → Remote access and show the QR code.',
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              ButtonRow(children: [
                MfButton(label: 'Scan QR code', icon: 'camera', primary: true, onPressed: _scan),
                MfButton(label: 'Paste link', icon: 'import', onPressed: _paste),
              ]),
              const SizedBox(height: 12),
              TextField(
                controller: _link,
                onChanged: _linkChanged,
                autocorrect: false,
                decoration: const InputDecoration(hintText: 'Or paste a mediaflo://pair link here'),
              ),
            ]),
          ),
          const SizedBox(height: 14),
          MfCard(
            title: 'Details',
            description: 'Use its Tailscale name or address, with Tailscale on both devices. Or, with local network access on in '
                'MediaFlo there, its local address, such as 192.168.1.20, while this device is on the same network. With both, '
                'the local address is tried first.',
            child: Column(children: [
              _field(_name, 'Name', hint: 'Media server'),
              _field(_address, 'Tailscale name or address', hint: 'media-server or 100.x.y.z', keyboard: TextInputType.url),
              _field(_lan, 'Local network address (optional)', hint: '192.168.1.20 or nas.local', keyboard: TextInputType.url),
              _field(_port, 'Port', keyboard: TextInputType.number),
              _field(_code, 'Pairing code', hint: 'K7QM-2HXP-9RTD-4WVA', capitals: true),
            ]),
          ),
          if (_problem != null) ...[
            const SizedBox(height: 14),
            MfBanner(level: 'bad', title: _problem!),
          ],
          const SizedBox(height: 18),
          Align(
            alignment: Alignment.centerRight,
            child: MfButton(label: widget.existing == null ? 'Add computer' : 'Save', primary: true, onPressed: _save),
          ),
          const SizedBox(height: 8),
          Text('The pairing code gives full control of that MediaFlo. It is kept in this device\'s secure storage.',
              style: TextStyle(color: c.muted, fontSize: 12)),
        ]),
      ),
    );
  }

  Widget _field(TextEditingController controller, String label,
      {String? hint, TextInputType? keyboard, bool capitals = false}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(label, style: TextStyle(color: context.mf.muted, fontSize: 12, fontWeight: FontWeight.w600)),
        const SizedBox(height: 5),
        TextField(
          controller: controller,
          keyboardType: keyboard,
          autocorrect: false,
          enableSuggestions: false,
          textCapitalization: capitals ? TextCapitalization.characters : TextCapitalization.none,
          decoration: InputDecoration(hintText: hint),
        ),
      ]),
    );
  }
}
