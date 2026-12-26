import 'dart:async';
import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../api/models.dart';
import '../api/remote_api.dart';
import '../state/connection.dart';
import '../theme/mf_colors.dart';
import '../theme/mf_icon.dart';
import '../theme/mf_theme.dart';
import '../theme/widgets.dart';
import 'common.dart';
import 'words.dart';

/// Grab frame, as the desktop's: choose a moment in the video there and use that frame as the file's artwork
/// (MediaFlo 1.18.1 and later). The previews are small; the frame used is taken there at full resolution. Pops with
/// true once the frame is being taken.
class FramePage extends StatefulWidget {
  const FramePage({super.key, required this.itemId, required this.name});
  final String itemId;
  final String name;

  @override
  State<FramePage> createState() => _FramePageState();
}

class _FramePageState extends State<FramePage> {
  double _duration = 0;
  int _position = 0;
  String _preview = '';
  String _problem = '';
  bool _loading = true;
  Timer? _debounce;
  Timer? _poll;
  int _asked = 0;

  RemoteConnection get _connection => context.read<RemoteConnection>();

  int get _maximum => _duration > 1 ? _duration.floor() - 1 : 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _ask(null));
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _poll?.cancel();
    super.dispose();
  }

  /// Asks for the preview at [seconds], or for how the last one is coming along; it keeps asking until it is in.
  Future<void> _ask(int? seconds) async {
    final serial = ++_asked;
    _poll?.cancel();
    try {
      final result = await _connection.api.send('file_frame', {'item': widget.itemId, 'seconds': ?seconds});
      if (!mounted || serial != _asked) return;
      final raw = result.data['frame'];
      if (raw is! Map) {
        setState(() {
          _loading = false;
          _problem = result.message.isNotEmpty ? result.message : Words.needsNewer;
        });
        return;
      }
      final frame = Map<String, dynamic>.from(raw);
      final first = _duration == 0;
      setState(() {
        _duration = (frame['duration'] is num) ? (frame['duration'] as num).toDouble() : 0;
        if (first) _position = whole(frame['seconds']).clamp(0, _maximum);
        if (str(frame['preview']).isNotEmpty) _preview = str(frame['preview']);
        _problem = str(frame['error']);
        _loading = flag(frame['running']);
      });
      if (_loading) _poll = Timer(const Duration(milliseconds: 400), () => _ask(null));
    } on RemoteException catch (e) {
      if (mounted && serial == _asked) setState(() => _problem = e.message);
    }
  }

  void _move(int seconds) {
    final next = seconds.clamp(0, _maximum);
    if (next == _position && _preview.isNotEmpty) return;
    setState(() {
      _position = next;
      _loading = true;
    });
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 250), () => _ask(next));
  }

  Future<void> _use() async {
    final result = await _connection.perform('file_frame_use', {'item': widget.itemId, 'seconds': _position});
    if (mounted && result.ok) Navigator.pop(context, true);
  }

  static String _time(num seconds) {
    final total = seconds.floor();
    final hours = total ~/ 3600, minutes = (total % 3600) ~/ 60, rest = total % 60;
    String two(int n) => n.toString().padLeft(2, '0');
    return hours > 0 ? '$hours:${two(minutes)}:${two(rest)}' : '${two(minutes)}:${two(rest)}';
  }

  @override
  Widget build(BuildContext context) {
    final c = context.mf;
    final ready = _duration > 0;
    return Scaffold(
      appBar: AppBar(title: const Text(Words.frameTitle)),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Expanded(
              child: ListView(children: [
                Muted(Words.frameSummary),
                const SizedBox(height: 4),
                Muted(widget.name, size: 11.5),
                const SizedBox(height: 12),
                AspectRatio(
                  aspectRatio: 16 / 9,
                  child: Container(
                    decoration: BoxDecoration(color: Colors.black, borderRadius: BorderRadius.circular(MfRadius.control), border: Border.all(color: c.border)),
                    clipBehavior: Clip.antiAlias,
                    child: Stack(fit: StackFit.expand, children: [
                      if (_preview.startsWith('data:image/'))
                        Image.memory(base64Decode(_preview.substring(_preview.indexOf(',') + 1)), fit: BoxFit.contain, gaplessPlayback: true)
                      else
                        Center(child: _loading ? Muted(Words.frameLoading) : MfIcon('video', color: c.muted, size: 30)),
                      if (_loading && _preview.isNotEmpty)
                        const Align(alignment: Alignment.bottomCenter, child: LinearProgressIndicator(minHeight: 3)),
                    ]),
                  ),
                ),
                if (_problem.isNotEmpty) ...[const SizedBox(height: 10), MfBanner(level: 'orange', title: _problem)],
                const SizedBox(height: 14),
                Text(Words.position, style: TextStyle(color: c.muted, fontSize: 12, fontWeight: FontWeight.w600)),
                Slider(
                  value: _position.toDouble().clamp(0, _maximum.toDouble()),
                  max: _maximum > 0 ? _maximum.toDouble() : 1,
                  onChanged: ready ? (v) => _move(v.round()) : null,
                ),
                Row(children: [
                  MfButton(label: Words.frameBack, onPressed: ready ? () => _move(_position - 5) : null),
                  Expanded(
                    child: Text(ready ? '${_time(_position)} / ${_time(_duration)}' : '',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: c.text, fontSize: 14, fontWeight: FontWeight.w600, fontFeatures: const [FontFeature.tabularFigures()])),
                  ),
                  MfButton(label: Words.frameForward, onPressed: ready ? () => _move(_position + 5) : null),
                ]),
              ]),
            ),
            const SizedBox(height: 10),
            Row(children: [
              const Spacer(),
              MfButton(label: Words.cancel, onPressed: () => Navigator.pop(context, false)),
              const SizedBox(width: 8),
              MfButton(label: Words.useFrame, icon: 'camera', primary: true, onPressed: ready ? _use : null),
            ]),
          ]),
        ),
      ),
    );
  }
}
