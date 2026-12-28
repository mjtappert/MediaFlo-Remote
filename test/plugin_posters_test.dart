import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mediaflo_remote/api/models.dart';
import 'package:mediaflo_remote/api/remote_api.dart';
import 'package:mediaflo_remote/data/computer.dart';
import 'package:mediaflo_remote/state/connection.dart';
import 'package:mediaflo_remote/theme/mf_colors.dart';
import 'package:mediaflo_remote/theme/mf_theme.dart';
import 'package:mediaflo_remote/ui/plugin_posters.dart';
import 'package:mediaflo_remote/ui/plugins_tab.dart';
import 'package:provider/provider.dart';

import 'support/sample.dart';

const computer = Computer(id: 'a', name: 'Media server', address: 'media-server', port: 47823, code: 'k7qm-2hxp-9rtd-4wva');

/// A 1x1 PNG.
const _png = 'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M/wHwAEBgIApD5fRAAAAABJRU5ErkJggg==';

Map<String, Object?> _action(String key, String label, {String confirm = '', bool items = false}) => {
      'key': key, 'label': label, 'icon': '', 'note': '', 'enabled': true, 'primary': false, 'danger': false,
      'confirm': confirm, 'pick': '', 'extensions': [], 'items': items,
    };

Map<String, Object?> _panel({String? layout, bool rich = true}) => {
      'id': 'library', 'name': 'Library', 'icon': 'video', 'color': '', 'open': true, 'remote': true,
      'activity': [], 'summary': '', 'settings': [],
      'actions': [_action('scan', 'Scan', items: true)],
      'layout': ?layout,
      'items': [
        {
          'id': 'm1', 'title': 'Arrival', 'detail': '2016 · 74 GiB', 'status': 'Ready', 'level': 'good', 'progress': -1,
          if (rich) ...{'image': 'iaaaa', 'badge': '4K HDR', 'percent': 80, 'opens': true},
        },
        {
          'id': 'm2', 'title': 'Brazil', 'detail': '1985', 'status': '', 'level': 'muted', 'progress': -1,
          if (rich) ...{'image': 'ibbbb', 'badge': '', 'percent': -1, 'opens': false},
        },
      ],
    };

Map<String, Object?> _state(Map<String, Object?> panel, {bool images = true}) => {
      ...sampleState,
      'panels': [panel],
      if (images) 'pluginImages': true,
    };

final _details = {
  'id': 'm1', 'title': 'Arrival (2016)', 'subtitle': 'Movie · 74.4 GiB', 'image': 'iaaaa', 'backdrop': 'iback',
  'text': 'A linguist is recruited.', 'badges': [{'label': 'HDR10', 'level': 'info'}],
  'sections': [
    {
      'heading': 'Video and audio',
      'facts': [{'label': 'Video', 'value': '2160p H265', 'badge': 'Fast start', 'level': 'good'}],
      'rows': [{'id': 'r1', 'title': 'Season 1', 'detail': '10 episodes', 'status': '1 missing', 'level': 'warning'}],
    },
  ],
  'actions': [_action('fix', 'Fix it'), _action('drop', 'Delete files', confirm: 'Delete them?')],
};

http.Response _json(Object data, [int status = 200]) =>
    http.Response.bytes(utf8.encode(jsonEncode(data)), status, headers: {'content-type': 'application/json; charset=utf-8'});

class _Harness {
  _Harness(Map<String, Object?> state) {
    connection = RemoteConnection(
      computer,
      interval: const Duration(hours: 1),
      api: RemoteApi(computer, client: MockClient((r) async {
        if (r.method != 'POST') return _json(state);
        final body = Map<String, dynamic>.from(jsonDecode(r.body) as Map);
        sent.add(body);
        switch (body['action']) {
          case 'plugin_image':
            return body['image'] == 'iaaaa' || body['image'] == 'iback'
                ? _json({'ok': true, 'image': 'data:image/png;base64,$_png'})
                : _json({'ok': false, 'error': 'unknown'}, 409);
          case 'plugin_details':
            return _json({'ok': true, 'message': '', 'details': _details});
          default:
            return _json({'ok': true, 'message': 'Done it.'});
        }
      })),
    );
  }
  late final RemoteConnection connection;
  final sent = <Map<String, dynamic>>[];

  List<Map<String, dynamic>> of(String action) => [for (final b in sent) if (b['action'] == action) b];
}

Future<_Harness> _show(WidgetTester tester, Map<String, Object?> state) async {
  tester.view.devicePixelRatio = 2;
  tester.view.physicalSize = const Size(780, 1688);
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  final h = _Harness(state);
  await tester.runAsync(h.connection.refresh);
  await tester.pumpWidget(MaterialApp(
    theme: buildMfTheme(MfColors.darkTheme),
    home: ChangeNotifierProvider<RemoteConnection>.value(value: h.connection, child: const Scaffold(body: PluginsTab())),
  ));
  await _settle(tester);
  return h;
}

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 4; i++) {
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 30)));
    await tester.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  group('model', () {
    test('reads the new keys', () {
      final state = RemoteState.fromJson(_state({
        ..._panel(layout: 'posters'),
        'details': _details,
      }));
      expect(state.pluginImages, isTrue);
      final panel = state.panels.single;
      expect(panel.layout, 'posters');
      final item = panel.items.first;
      expect([item.image, item.badge, item.percent, item.opens], ['iaaaa', '4K HDR', 80, true]);
      final d = panel.details!;
      expect([d.id, d.title, d.subtitle, d.image, d.backdrop, d.text], ['m1', 'Arrival (2016)', 'Movie · 74.4 GiB', 'iaaaa', 'iback', 'A linguist is recruited.']);
      expect(d.badges.single.label, 'HDR10');
      expect(d.badges.single.level, 'info');
      final s = d.sections.single;
      expect(s.heading, 'Video and audio');
      expect([s.facts.single.label, s.facts.single.value, s.facts.single.badge, s.facts.single.level], ['Video', '2160p H265', 'Fast start', 'good']);
      expect([s.rows.single.id, s.rows.single.title, s.rows.single.detail, s.rows.single.status, s.rows.single.level],
          ['r1', 'Season 1', '10 episodes', '1 missing', 'warning']);
      expect(d.actions.map((a) => a.key), ['fix', 'drop']);
      expect(d.actions.last.confirm, 'Delete them?');
    });

    test('absent keys give what older MediaFlo implies', () {
      final state = RemoteState.fromJson(_state(_panel(rich: false), images: false));
      expect(state.pluginImages, isFalse);
      final panel = state.panels.single;
      expect(panel.layout, 'list');
      expect(panel.details, isNull);
      final item = panel.items.first;
      expect([item.image, item.badge, item.percent, item.opens], ['', '', -1, false]);
      expect(PluginPanel.fromJson({'id': 'x', 'details': null, 'layout': 'weird'}).layout, 'list');
    });

    test('ring colors follow the thresholds', () {
      Color at(int p) => percentColor(MfColors.darkTheme, p);
      expect(at(0), MfColors.bad);
      expect(at(39), MfColors.bad);
      expect(at(40), MfColors.warning);
      expect(at(74), MfColors.warning);
      expect(at(75), MfColors.yellow);
      expect(at(99), MfColors.yellow);
      expect(at(100), MfColors.good);
    });
  });

  group('image cache', () {
    test('asks once per token and size, and no more than 4 at a time', () async {
      var running = 0, most = 0;
      final connection = RemoteConnection(
        computer,
        api: RemoteApi(computer, client: MockClient((r) async {
          running++;
          most = running > most ? running : most;
          await Future<void>.delayed(const Duration(milliseconds: 10));
          running--;
          return _json({'ok': true, 'image': 'data:image/png;base64,$_png'});
        })),
      );
      final results = await Future.wait([for (var i = 0; i < 10; i++) connection.images.load('p', 't$i')]);
      expect(results.every((b) => b != null), isTrue);
      expect(most, lessThanOrEqualTo(4));
      expect(connection.images.requests, 10);
      await connection.images.load('p', 't1');
      await connection.images.load('p', 't1');
      expect(connection.images.requests, 10);
      await connection.images.load('p', 't1', size: 'large');
      expect(connection.images.requests, 11);
      await connection.images.load('other', 't1');
      expect(connection.images.requests, 12);
    });
  });

  group('panel', () {
    testWidgets('posters render as tiles, with a letter until or without a picture', (tester) async {
      final h = await _show(tester, _state(_panel(layout: 'posters')));
      expect(find.byType(PosterTile), findsNWidgets(2));
      expect(find.text('Arrival'), findsOneWidget);
      expect(find.text('4K HDR'), findsOneWidget);
      expect(find.byKey(const Key('percentRing')), findsOneWidget);
      // Brazil's image is refused: it keeps its first letter. Arrival's arrived, so no letter.
      expect(find.text('B'), findsOneWidget);
      expect(find.text('A'), findsNothing);
      expect(find.byType(Image), findsOneWidget);
      expect(h.of('plugin_image').map((b) => b['size']).toSet(), {'small'});
      expect(h.of('plugin_image').every((b) => b['plugin'] == 'library'), isTrue);
    });

    testWidgets('two tiles across on a narrow phone', (tester) async {
      await _show(tester, _state(_panel(layout: 'posters')));
      final a = tester.getTopLeft(find.byType(PosterTile).at(0));
      final b = tester.getTopLeft(find.byType(PosterTile).at(1));
      expect(a.dy, b.dy);
      expect(b.dx, greaterThan(a.dx));
    });

    testWidgets('a list panel is unchanged, with or without the new keys', (tester) async {
      for (final panel in [_panel(layout: 'list'), _panel(rich: false)]) {
        final h = await _show(tester, _state(panel));
        expect(find.byType(PosterTile), findsNothing);
        expect(find.byType(Checkbox), findsWidgets);
        expect(find.text('Arrival'), findsOneWidget);
        expect(h.of('plugin_image'), isEmpty);
      }
    });

    testWidgets('posters need a MediaFlo that sends images', (tester) async {
      await _show(tester, _state(_panel(layout: 'posters'), images: false));
      expect(find.byType(PosterTile), findsNothing);
      expect(find.text('Arrival'), findsOneWidget);
    });

    testWidgets('long press selects, and the check toggles, for actions that work on items', (tester) async {
      await _show(tester, _state(_panel(layout: 'posters')));
      await tester.longPress(find.byType(PosterTile).at(1));
      await tester.pump();
      expect(find.text('1 selected'), findsOneWidget);
      // With something selected, a tap toggles even on a tile that opens.
      await tester.tap(find.byType(PosterTile).at(0));
      await tester.pump();
      expect(find.text('2 selected'), findsOneWidget);
      await tester.tap(find.byType(PosterTile).at(0));
      await tester.pump();
      expect(find.text('1 selected'), findsOneWidget);
    });

    testWidgets('a tile that opens asks for details and shows them; actions run and ask again', (tester) async {
      final h = await _show(tester, _state(_panel(layout: 'posters')));
      await tester.tap(find.text('Arrival'));
      await _settle(tester);
      expect(h.of('plugin_details').single, containsPair('item', 'm1'));
      expect(h.of('plugin_details').single, containsPair('plugin', 'library'));
      expect(find.text('Arrival (2016)'), findsWidgets);
      expect(find.text('Movie · 74.4 GiB'), findsOneWidget);
      expect(find.text('HDR10'), findsOneWidget);
      expect(find.text('A linguist is recruited.'), findsOneWidget);
      expect(find.text('Video and audio'), findsOneWidget);
      expect(find.text('2160p H265'), findsOneWidget);
      expect(find.text('Fast start'), findsOneWidget);
      expect(find.text('Season 1'), findsOneWidget);
      expect(find.text('1 missing'), findsOneWidget);
      expect(find.text('Fix it'), findsOneWidget);
      // The backdrop is asked for large.
      expect(h.of('plugin_image').any((b) => b['size'] == 'large' && b['image'] == 'iback'), isTrue);

      await tester.tap(find.text('Fix it'));
      await _settle(tester);
      final action = h.of('plugin_action').single;
      expect(action, containsPair('key', 'fix'));
      expect(action['items'], ['m1']);
      expect(h.of('plugin_details'), hasLength(2));
      expect(find.text('Done it.'), findsWidgets);

      // An action with confirm asks first, and does nothing when declined.
      await tester.tap(find.text('Delete files'));
      await _settle(tester);
      expect(find.text('Delete them?'), findsOneWidget);
      await tester.tap(find.text('Cancel'));
      await _settle(tester);
      expect(h.of('plugin_action'), hasLength(1));

      // Pulling down asks again.
      await tester.fling(find.text('Video and audio'), const Offset(0, 500), 1000);
      await _settle(tester);
      expect(h.of('plugin_details'), hasLength(3));
    });

    testWidgets('a tile that does not open selects instead', (tester) async {
      final h = await _show(tester, _state(_panel(layout: 'posters')));
      await tester.tap(find.text('Brazil'));
      await tester.pump();
      expect(find.text('1 selected'), findsOneWidget);
      expect(h.of('plugin_details'), isEmpty);
    });
  });

  group('fact grid', () {
    Future<void> grid(WidgetTester tester, double width, List<DetailsFact> facts) async {
      await tester.pumpWidget(MaterialApp(
        theme: buildMfTheme(MfColors.darkTheme),
        home: Scaffold(body: Align(alignment: Alignment.topLeft, child: SizedBox(width: width, child: FactGrid(facts: facts)))),
      ));
    }

    DetailsFact f(String label, String value, [String badge = '']) => DetailsFact(label: label, value: value, badge: badge, level: 'warn');

    test('columns follow the width', () {
      expect(FactGrid.columnsFor(300), 1);
      expect(FactGrid.columnsFor(360), 2);
      expect(FactGrid.columnsFor(700), 4);
      expect(FactGrid.columnsFor(2000), 4);
    });

    testWidgets('tiles share a width per column and a height per row, and long values wrap', (tester) async {
      await grid(tester, 360, [
        f('Video', 'HEVC 3840x2160 HDR10 with a long description that wraps', 'Large'),
        f('Audio', 'AAC'),
        f('Subtitles', 'English'),
      ]);
      expect(tester.takeException(), isNull);
      Size size(String value) => tester.getSize(find.ancestor(of: find.text(value), matching: find.byType(Container)).first);
      final a = size('HEVC 3840x2160 HDR10 with a long description that wraps');
      final b = size('AAC');
      final last = size('English');
      expect(a.width, b.width);
      expect(a.height, b.height);
      expect(last.width, a.width);
      expect(last.height, lessThan(a.height));
    });
  });
}
