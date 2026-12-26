import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mediaflo_remote/api/models.dart';
import 'package:mediaflo_remote/api/remote_api.dart';
import 'package:mediaflo_remote/data/computer.dart';
import 'package:mediaflo_remote/data/computer_store.dart';
import 'package:mediaflo_remote/data/pairing_link.dart';
import 'package:mediaflo_remote/data/storage.dart';
import 'package:mediaflo_remote/state/connection.dart';
import 'package:mediaflo_remote/state/theme_settings.dart';

const computer = Computer(id: 'a', name: 'Media server', address: 'media-server', port: 47823, code: 'k7qm-2hxp-9rtd-4wva');

final sampleState = {
  'api': 1,
  'name': 'media-server',
  'version': '1.17.3',
  'platform': 'linux',
  'busy': false,
  'writing': false,
  'message': '',
  'automation': {'level': 'good', 'headline': 'Next look at 18:29', 'details': 'Last look at 18:24', 'words': 'x', 'enabled': true, 'paused': false, 'canRun': true, 'canPause': true},
  'looks': [
    {
      'key': '1', 'time': '18:24', 'summary': 'Automation: 2 set aside earlier.', 'level': 'orange', 'running': false,
      'files': [
        {'path': '/tv/a.mp4', 'name': 'a.mp4', 'level': 'orange', 'status': 'Set aside', 'why': 'No episode', 'canTryNow': false},
      ],
    },
  ],
  'items': [
    {'id': '/tv/a.mp4', 'name': 'a.mp4', 'newName': 'A - S01E01.mp4', 'level': 'ready', 'state': 'ready', 'status': 'Ready', 'group': 'ready', 'matched': true, 'score': 92, 'locked': false},
  ],
  'plugins': [
    {'key': '/plugins/spindle', 'title': 'Spindle', 'detail': 'Ripping', 'busy': true, 'value': 0.61, 'paused': false, 'status': 'Ripping', 'file': 'Title 00', 'canPause': true, 'canResume': false, 'canStop': true},
  ],
  'panels': [
    {
      'id': 'spindle', 'name': 'Spindle', 'icon': 'video', 'color': '#fff', 'open': true, 'remote': true,
      'activity': ['/plugins/spindle', 'spindle'], 'summary': 'Ripping THE_MATRIX',
      'items': [{'id': 't0', 'title': 'Title 00', 'detail': '1:50:12', 'status': '', 'level': 'muted', 'progress': -1}],
      'settings': [
        {'key': 'mode', 'type': 'choice', 'label': 'What to', 'note': '', 'enabled': true, 'value': 'titles', 'options': [{'value': 'titles', 'label': 'Rip titles'}]},
        {'key': 'eject', 'type': 'switch', 'label': 'Eject', 'note': '', 'enabled': true, 'value': true},
        {'key': 'n', 'type': 'number', 'label': 'N', 'note': '', 'enabled': true, 'value': 3, 'minimum': 1, 'maximum': 9, 'suffix': ''},
      ],
      'actions': [
        {'key': 'rip_main', 'label': 'Rip main feature', 'icon': '', 'note': '', 'enabled': true, 'primary': false, 'danger': false, 'confirm': '', 'pick': '', 'extensions': [], 'items': false},
        {'key': 'add', 'label': 'Add files', 'icon': 'add', 'note': '', 'enabled': true, 'primary': true, 'danger': false, 'confirm': '', 'pick': 'files', 'extensions': ['mkv'], 'items': false},
      ],
    },
  ],
  'places': [{'name': 'Home', 'path': '/home/me'}],
};

RemoteApi apiWith(MockClientHandler handler) => RemoteApi(computer, client: MockClient(handler));

void main() {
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
      expect(panel.activityKey, '/plugins/spindle');
      expect(panel.settings.map((s) => s.type), [SettingTypeChecks.choice, SettingTypeChecks.sw, SettingTypeChecks.number]);
      expect(panel.actions.last.pick.name, 'files');
      expect(panel.actions.first.group, 'Rip');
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
  });
}

// Shorthand so the settings assertion reads clearly.
class SettingTypeChecks {
  static const choice = SettingType.choice;
  static const sw = SettingType.switchType;
  static const number = SettingType.number;
}
