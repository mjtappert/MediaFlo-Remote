import 'dart:convert';
import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mediaflo_remote/api/models.dart';
import 'package:mediaflo_remote/api/remote_api.dart';
import 'package:mediaflo_remote/data/computer.dart';
import 'package:mediaflo_remote/data/computer_store.dart';
import 'package:mediaflo_remote/state/app_prefs.dart';
import 'package:mediaflo_remote/state/notifier.dart';
import 'package:mediaflo_remote/theme/mf_colors.dart';
import 'package:mediaflo_remote/app.dart';
import 'package:mediaflo_remote/state/theme_settings.dart';
import 'package:mediaflo_remote/ui/words.dart' as words_ui;
import 'package:mediaflo_remote/data/pairing_link.dart';
import 'package:mediaflo_remote/data/storage.dart';
import 'package:mediaflo_remote/state/connection.dart';
import 'package:mediaflo_remote/version.dart';
import 'package:mediaflo_remote/ui/rename_page.dart';

import 'support/sample.dart';

abstract class RenamePageNatural {
  static int compare(String a, String b) => RenamePageState.natural(a, b);
}

const computer = Computer(id: 'a', name: 'Media server', address: 'media-server', port: 47823, code: 'k7qm-2hxp-9rtd-4wva');

RemoteApi apiWith(MockClientHandler handler) => RemoteApi(computer, client: MockClient(handler));

void main() {
  test('what is new at a computer since it was last seen, and nothing the first time', () async {
    RemoteState state(List<Map<String, Object?>> looks, List<Map<String, Object?>> plugins, List<String> levels) =>
        RemoteState.fromJson({
          'api': 1, 'name': 'NAS', 'version': '1.19.0', 'looks': looks, 'plugins': plugins,
          'items': [for (final (i, level) in levels.indexed) {'id': '/f$i', 'name': 'f$i.mkv', 'level': level}],
        });
    final store = SnapshotStore(MemoryStorage());
    final first = state([{'key': 'a', 'summary': 'Applied 2 files.', 'running': false}],
        [{'key': 'courier', 'title': 'Courier'}], ['ready']);
    expect(await store.observe('nas', 'NAS', first), isEmpty);
    final later = state([
      {'key': 'a', 'summary': 'Applied 2 files.', 'running': false},
      {'key': 'b', 'summary': 'Applied 3 files.', 'running': false},
      {'key': 'c', 'summary': 'Looking…', 'running': true},
    ], [], ['ready', 'orange', 'red']);
    expect(await store.observe('nas', 'NAS', later),
        [const Note('NAS', 'Applied 3 files.'), const Note('NAS', 'Courier is done.'), const Note('NAS', '2 files need a look.')]);
    expect(await store.observe('nas', 'NAS', later), isEmpty);
  });

  test("a computer's palette becomes the app's colors, and anything not a color is left out", () {
    final colors = MfColors.fromPalette({'background': '#1a1b26', 'foreground': '#c0caf5', 'accent': '#7aa2f7'})!;
    expect(colors.window, const Color(0xFF1A1B26));
    expect(colors.accent, const Color(0xFF7AA2F7));
    expect(colors.dark, isTrue);
    expect(MfColors.fromPalette({'background': '#1a1b26', 'foreground': 'blue', 'accent': '#7aa2f7'}), isNull);
    expect(MfColors.fromPalette(const {}), isNull);
  });

  testWidgets("following the computer's theme uses its colors once it sends them", (tester) async {
    final prefs = AppPrefs(MemoryStorage());
    await prefs.setThemeFromComputer(true);
    await tester.pumpWidget(MediaFloRemoteApp(computers: ComputerStore(MemoryStorage()), themeSettings: ThemeSettings(MemoryStorage()), prefs: prefs));
    Color accent() => Theme.of(tester.element(find.byType(Scaffold).first)).extension<MfColors>()!.accent;
    expect(accent(), anyOf(MfColors.lightTheme.accent, MfColors.darkTheme.accent));
    prefs.noteComputerTheme('nas', 'dark', {'background': '#1a1b26', 'foreground': '#c0caf5', 'accent': '#7aa2f7'});
    await tester.pumpAndSettle();
    expect(accent(), const Color(0xFF7AA2F7));
  });

  test("the app follows each computer's colors, or one computer's for all, kept between launches", () async {
    final storage = MemoryStorage();
    final prefs = AppPrefs(storage);
    await prefs.load();
    expect(prefs.themeFromComputer, isTrue);
    prefs.noteComputerTheme('nas', 'dark', {'background': '#1a1b26', 'foreground': '#c0caf5', 'accent': '#7aa2f7'});
    expect(prefs.computerPalette['accent'], '#7aa2f7');
    prefs.noteComputerTheme('vm', 'light', {'background': '#ffffff', 'foreground': '#111111', 'accent': '#ff0000'});
    expect((prefs.computerTheme, prefs.computerPalette['accent']), ('light', '#ff0000'));
    await prefs.setColorsFrom('nas');
    expect((prefs.computerTheme, prefs.computerPalette['accent']), ('dark', '#7aa2f7'));
    await Future<void>.delayed(Duration.zero);
    final again = AppPrefs(storage);
    await again.load();
    expect((again.colorsFrom, again.computerPalette['accent']), ('nas', '#7aa2f7'));
  });

  test('how long ago, in a few words', () {
    final now = DateTime(2026, 12, 26, 12);
    expect(words_ui.Words.ago(now.subtract(const Duration(seconds: 3)), now), 'just now');
    expect(words_ui.Words.ago(now.subtract(const Duration(seconds: 40)), now), '40 s ago');
    expect(words_ui.Words.ago(now.subtract(const Duration(minutes: 5)), now), '5 min ago');
    expect(words_ui.Words.ago(now.subtract(const Duration(hours: 3)), now), '3 h ago');
    expect(words_ui.Words.ago(now.subtract(const Duration(days: 2)), now), '2 d ago');
  });

  test('the app keeps its own choices, notifications on until turned off', () async {
    final storage = MemoryStorage();
    final prefs = AppPrefs(storage);
    await prefs.load();
    expect(prefs.notifications, isTrue);
    await prefs.setNotifications(false);
    await prefs.setPinned('a', true);
    await prefs.noteSeen('a', DateTime(2026, 12, 26, 12));
    final again = AppPrefs(storage);
    await again.load();
    expect(again.notifications, isFalse);
    expect(again.pinned, {'a'});
    expect(again.lastSeen('a'), DateTime(2026, 12, 26, 12));
  });

  test('appVersion matches pubspec.yaml', () {
    final line = File('pubspec.yaml').readAsLinesSync().firstWhere((l) => l.startsWith('version:'));
    expect(line.split(':').last.trim().split('+').first, appVersion);
  });

  group('RemoteApi', () {
    test('fetchState sends the cleaned code as a bearer token and parses the state', () async {
      late http.Request seen;
      final api = apiWith((request) async {
        seen = request;
        return http.Response(jsonEncode(sampleState), 200);
      });
      final state = await api.fetchState();
      expect(seen.url.toString(), 'http://media-server:47823/api/v1/state');
      expect(seen.headers['Authorization'], 'Bearer K7QM2HXP9RTD4WVA');
      expect(state.name, 'media-server');
      expect(state.automation.canRun, isTrue);
      expect(state.looks.single.files.single.status, 'Set aside');
      expect(state.items.single.score, 92);
      expect(state.plugins.single.value, 0.61);
      final panel = state.panels.single;
      expect(panel.activityKeys, ['/plugins/subtext', 'subtext']);
      expect(panel.color, '');
      expect(panel.settings.map((s) => s.type), [SettingTypeChecks.choice, SettingTypeChecks.sw, SettingTypeChecks.number]);
      expect(panel.actions.last.pick.name, 'files');
    });

    test('brackets IPv6 addresses', () async {
      late Uri url;
      final api = RemoteApi(computer.copyWith(address: 'fd7a:115c:a1e0::1'), client: MockClient((r) async {
        url = r.url;
        return http.Response(jsonEncode(sampleState), 200);
      }));
      await api.fetchState();
      expect(url.host, 'fd7a:115c:a1e0::1');
      expect(url.toString(), startsWith('http://[fd7a:115c:a1e0::1]:47823'));
    });

    test('401 is a wrong code and 429 is too many attempts', () async {
      expect(() => apiWith((r) async => http.Response('{"error":"x"}', 401)).fetchState(),
          throwsA(isA<RemoteException>().having((e) => e.kind, 'kind', RemoteErrorKind.wrongCode)));
      expect(() => apiWith((r) async => http.Response('{"error":"x"}', 429)).fetchState(),
          throwsA(isA<RemoteException>().having((e) => e.kind, 'kind', RemoteErrorKind.tooManyAttempts)));
    });

    test('a different API version is refused', () async {
      final api = apiWith((r) async => http.Response(jsonEncode({...sampleState, 'api': 2}), 200));
      expect(api.fetchState(), throwsA(isA<RemoteException>().having((e) => e.kind, 'kind', RemoteErrorKind.otherVersion)));
    });

    test('a 409 refusal is a result, not an error', () async {
      late Map<String, dynamic> sent;
      final api = apiWith((r) async {
        sent = jsonDecode(r.body) as Map<String, dynamic>;
        return http.Response(jsonEncode({'ok': false, 'message': 'Automation is off'}), 409);
      });
      final result = await api.send('run_automation', {'x': 1});
      expect(sent, {'action': 'run_automation', 'x': 1});
      expect(result.ok, isFalse);
      expect(result.message, 'Automation is off');
    });

    test('browse returns the listing and raises on refusal', () async {
      final ok = apiWith((r) async => http.Response(
          jsonEncode({'ok': true, 'message': '', 'listing': {'path': '/a', 'parent': '/', 'folders': [{'name': 'b', 'path': '/a/b'}], 'files': [{'name': 'c.mkv', 'path': '/a/c.mkv', 'size': 5}], 'more': false}}), 200));
      final listing = await ok.browse('/a', extensions: ['mkv']);
      expect(listing.folders.single.name, 'b');
      expect(listing.files.single.size, 5);
      final refused = apiWith((r) async => http.Response(jsonEncode({'ok': false, 'message': 'Off'}), 409));
      expect(refused.browse('/a'), throwsA(isA<RemoteException>()));
    });

    test('a timeout explains what to check', () async {
      final api = RemoteApi(computer, timeout: const Duration(milliseconds: 20), client: MockClient((r) async {
        await Future<void>.delayed(const Duration(milliseconds: 200));
        return http.Response('{}', 200);
      }));
      expect(api.fetchState(), throwsA(isA<RemoteException>().having((e) => e.kind, 'kind', RemoteErrorKind.timeout)));
    });
  });

  test('a browsable folder setting and its listing are read', () {
    final setting = PanelSetting.fromJson({
      'key': 'folder', 'type': 'folder', 'label': 'Upload folder', 'value': '/srv', 'browse': true,
      'listing': {'path': '/srv', 'parent': '/', 'loading': true, 'folders': [{'name': 'TV', 'path': '/srv/TV'}]},
    });
    expect(setting.type, SettingType.folder);
    expect((setting.value, setting.browse), ('/srv', true));
    expect(setting.listing!.folders.single.path, '/srv/TV');
    expect(setting.listing!.loading, isTrue);
    final old = PanelSetting.fromJson({'key': 'folder', 'type': 'text', 'label': 'Upload folder', 'value': '/srv'});
    expect((old.type, old.browse, old.listing), (SettingType.text, false, null));
  });

  test('batch rename sorts names as a person reads them', () {
    final names = ['Title10.mkv', 'title2.mkv', 'Title1.mkv', 'Extras.mkv']..sort(RenamePageNatural.compare);
    expect(names, ['Extras.mkv', 'Title1.mkv', 'title2.mkv', 'Title10.mkv']);
  });

  group('PairingLink', () {
    test('parses a link', () {
      final link = PairingLink.parse('mediaflo://pair?name=Media%20server&host=100.64.0.7&port=47900&code=K7QM-2HXP-9RTD-4WVA')!;
      expect(link.name, 'Media server');
      expect(link.host, '100.64.0.7');
      expect(link.port, 47900);
      expect(link.code, 'K7QM-2HXP-9RTD-4WVA');
    });
    test('defaults the port and rejects other text', () {
      expect(PairingLink.parse('mediaflo://pair?host=h&code=ABCD')!.port, 47823);
      expect(PairingLink.parse('https://example.com'), isNull);
      expect(PairingLink.parse('mediaflo://pair?host=h'), isNull);
      expect(PairingLink.parse('mediaflo://pair?code=ABCD'), isNull);
      expect(PairingLink.parse('not a link'), isNull);
    });
  });

  group('Local network', () {
    final print = 'c' * 64;
    test('a link with local network access carries the local address and certificate fingerprint', () {
      final link = PairingLink.parse('mediaflo://pair?name=nas&host=100.64.0.7&port=47823&code=K7QM-2HXP-9RTD-4WVA&lan=192.168.1.20&fp=$print')!;
      expect((link.host, link.lan, link.fingerprint), ('100.64.0.7', '192.168.1.20', print));
      // A computer without Tailscale has only its local address.
      final local = PairingLink.parse('mediaflo://pair?name=nas&host=&port=47823&code=K7QM&lan=192.168.1.20&fp=$print')!;
      expect((local.host, local.lan), ('', '192.168.1.20'));
      // A local address without a fingerprint to trust is left out.
      expect(PairingLink.parse('mediaflo://pair?host=&code=K7QM&lan=192.168.1.20'), isNull);
      expect(PairingLink.parse('mediaflo://pair?host=h&code=K7QM&lan=192.168.1.20&fp=xyz')!.lan, '');
    });

    test('local addresses and names use HTTPS, Tailscale ones plain HTTP', () {
      expect(['192.168.1.20', '10.0.0.4', '172.20.1.1', 'fd00::5', '[fd12::1]', 'nas.local', 'NAS.lan.'].map(secureHost), everyElement(isTrue));
      expect(['100.64.0.1', '172.32.0.1', 'media-server', 'media-server.tail1234.ts.net', 'fd7a:115c:a1e0::1', '8.8.8.8'].map(secureHost),
          everyElement(isFalse));
    });

    test('the local address is tried first, and the trusted certificate is kept', () {
      final computer = Computer(id: 'a', name: 'nas', address: 'media-server', port: 47823, code: 'K', lanAddress: '192.168.1.20', fingerprint: print);
      expect(computer.routes, ['192.168.1.20', 'media-server']);
      final again = Computer.decodeAll(Computer.encodeAll([computer])).single;
      expect((again.lanAddress, again.fingerprint), ('192.168.1.20', print));
      expect(Computer.fromJson({'id': 'b', 'address': 'x', 'fingerprint': 'not hex'})!.fingerprint, '');
    });

    test('the proof matches what MediaFlo sends', () {
      // remote.hello_proof('K7QM-2HXP-9RTD-4WVA', 'ab' * 16, 'c' * 64) in mediaflo/remote.py.
      expect(helloProof('k7qm 2hxp 9rtd 4wva', 'ab' * 16, print), 'da057ef10a379701f5b71ebdafc9078c1c8efbafe8ec9e092d6348b689974147');
    });

    test('tries the Tailscale address when the local one cannot be reached', () async {
      final asked = <String>[];
      final client = MockClient((request) async {
        asked.add(request.url.host);
        if (request.url.host == '192.168.1.20') throw const SocketException('Connection refused');
        return http.Response(jsonEncode({'api': 1, 'name': 'nas'}), 200);
      });
      final api = RemoteApi(
          Computer(id: 'a', name: 'nas', address: '100.64.0.7', port: 47823, code: 'K', lanAddress: '192.168.1.20', fingerprint: print),
          client: client);
      await api.fetchState();
      await api.fetchState();
      // The address that answered is kept for the next request.
      expect(asked, ['192.168.1.20', '100.64.0.7', '100.64.0.7']);
    });

    test('says what went wrong at each address when neither answers, and which one is in use', () async {
      final client = MockClient((request) async => throw const SocketException('Connection refused'));
      final api = RemoteApi(
          Computer(id: 'a', name: 'nas', address: '100.64.0.7', port: 47823, code: 'K', lanAddress: '172.31.43.106', fingerprint: print),
          client: client);
      expect((api.host, api.local), ('172.31.43.106', true));
      try {
        await api.fetchState();
        fail('should not connect');
      } on RemoteException catch (e) {
        expect(e.message, startsWith('On the local network (172.31.43.106): nas is not accepting connections at 172.31.43.106.'));
        expect(e.message, contains('\n\nOver Tailscale (100.64.0.7): nas is not accepting connections.'));
      }
    });
  });

  test('the file page uses what the computer says each card shows, and how many files there are', () {
    final details = FileDetails({'summaries': {'metadata': '9 of 13 fields change'}});
    expect(details.summaryFor('metadata'), '9 of 13 fields change');
    expect(FileDetails({}).summaryFor('metadata'), isNull);
    final state = RemoteState.fromJson({'api': 1, 'items': [], 'itemTotal': 1200});
    expect(state.itemTotal, 1200);
  });

  group('ComputerStore', () {
    test('saves, reloads, selects and removes computers', () async {
      final storage = MemoryStorage();
      final store = ComputerStore(storage);
      await store.load();
      expect(store.selected, isNull);
      final a = await store.add(name: 'A', address: 'a', port: 47823, code: 'C1');
      final b = await store.add(name: '', address: 'b', port: 5000, code: 'C2');
      expect(b.name, 'b');
      expect(store.selected!.id, b.id);
      await store.select(a.id);

      final again = ComputerStore(storage);
      await again.load();
      expect(again.computers.map((c) => c.address), ['a', 'b']);
      expect(again.selected!.id, a.id);

      await again.remove(a.id);
      expect(again.selected!.id, b.id);
    });
    test('ignores damaged saved data', () async {
      final storage = MemoryStorage()..values['computers'] = 'nope';
      final store = ComputerStore(storage);
      await store.load();
      expect(store.computers, isEmpty);
    });
  });

  group('ThemeSettings', () {
    test('follows the system until chosen, then remembers', () async {
      final storage = MemoryStorage();
      final settings = ThemeSettings(storage);
      await settings.load();
      expect(settings.mode, ThemeMode.system);
      await settings.setMode(ThemeMode.dark);
      final again = ThemeSettings(storage);
      await again.load();
      expect(again.mode, ThemeMode.dark);
    });
  });

  group('RemoteConnection', () {
    test('keeps the last state when a refresh fails, and stops on a wrong code', () async {
      var status = 200;
      final api = apiWith((r) async => http.Response(status == 200 ? jsonEncode(sampleState) : '{"error":"x"}', status));
      final connection = RemoteConnection(computer, api: api, interval: const Duration(hours: 1));
      await connection.refresh();
      expect(connection.state, isNotNull);
      expect(connection.error, isNull);
      status = 401;
      connection.start();
      await Future<void>.delayed(const Duration(milliseconds: 50));
      expect(connection.error!.kind, RemoteErrorKind.wrongCode);
      expect(connection.state, isNotNull);
      expect(connection.polling, isFalse);
      connection.dispose();
    });

    test('keeps what can wait for a computer that does not answer, and sends it once it does', () async {
      var down = false;
      final sent = <String>[];
      final api = apiWith((r) async {
        if (down) throw const SocketException('No route to host');
        if (r.method == 'POST') {
          sent.add('${(jsonDecode(r.body) as Map)['action']}');
          return http.Response('{"ok": true, "message": ""}', 200);
        }
        return http.Response(jsonEncode(sampleState), 200);
      });
      final connection = RemoteConnection(computer, api: api, interval: const Duration(hours: 1));
      await connection.refresh();
      down = true;
      await connection.refresh();
      expect(connection.stale, isTrue);
      expect((await connection.perform('run_automation')).ok, isTrue);
      expect((await connection.perform('remove', {'items': ['/a.mkv']})).ok, isFalse);
      expect(connection.waiting, ['run_automation']);
      down = false;
      await connection.refresh();
      await Future<void>.delayed(const Duration(milliseconds: 50));
      expect(sent, ['run_automation']);
      expect(connection.waiting, isEmpty);
      connection.dispose();
    });
  });
}

// Shorthand so the settings assertion reads clearly.
class SettingTypeChecks {
  static const choice = SettingType.choice;
  static const sw = SettingType.switchType;
  static const number = SettingType.number;
}
