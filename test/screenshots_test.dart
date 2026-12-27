// Renders the real screens offscreen with sample data and writes PNGs to build/screenshots/.
// Run: flutter test test/screenshots_test.dart
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mediaflo_remote/api/remote_api.dart';
import 'package:mediaflo_remote/app.dart';
import 'package:mediaflo_remote/data/computer_store.dart';
import 'package:mediaflo_remote/data/storage.dart';
import 'package:mediaflo_remote/state/connection.dart';
import 'package:mediaflo_remote/state/theme_settings.dart';
import 'package:mediaflo_remote/ui/common.dart';
import 'package:mediaflo_remote/theme/widgets.dart';

import 'support/sample.dart';
import 'support/sample_flow.dart';

final _frame = GlobalKey();

/// The apply requests the screens sent, for the tests that follow one through.
final applied = <Map>[];

http.Response _json(Object data) =>
    http.Response.bytes(utf8.encode(jsonEncode(data)), 200, headers: {'content-type': 'application/json; charset=utf-8'});

Future<void> _loadFonts() async {
  final sdk = Platform.environment['FLUTTER_ROOT'] ?? File(Platform.resolvedExecutable).parent.parent.parent.parent.path;
  final fonts = Directory('$sdk/bin/cache/artifacts/material_fonts');
  Future<ByteData> bytes(String name) async => ByteData.sublistView(await File('${fonts.path}/$name').readAsBytes());
  final roboto = FontLoader('Roboto');
  for (final f in ['Regular', 'Medium', 'Bold']) {
    roboto.addFont(bytes('Roboto-$f.ttf'));
  }
  await roboto.load();
  final icons = FontLoader('MaterialIcons')..addFont(bytes('MaterialIcons-Regular.otf'));
  await icons.load();
  // Roboto lacks some symbols (→, …, ·); a phone's system fonts have them, so the renderer borrows Noto Sans.
  final noto = File('/usr/share/fonts/noto/NotoSans-Regular.ttf');
  if (noto.existsSync()) {
    final fallback = FontLoader('Fallback')..addFont(Future.value(ByteData.sublistView(noto.readAsBytesSync())));
    await fallback.load();
  }
}

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 6; i++) {
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 40)));
    await tester.pump(const Duration(milliseconds: 120));
  }
}

Future<void> _save(WidgetTester tester, String name) async {
  await _settle(tester);
  await tester.runAsync(() async {
    final boundary = tester.renderObject<RenderRepaintBoundary>(find.byKey(_frame));
    final image = await boundary.toImage(pixelRatio: 2);
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    final file = File('build/screenshots/$name.png')..createSync(recursive: true);
    file.writeAsBytesSync(data!.buffer.asUint8List());
  });
}

Future<void> _app(WidgetTester tester, ThemeMode mode,
    {bool withComputer = true, bool browse = false, ButtonLabels labels = ButtonLabels.labels}) async {
  tester.view.devicePixelRatio = 2;
  tester.view.physicalSize = const Size(780, 1688);
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  final storage = MemoryStorage();
  final store = ComputerStore(storage);
  if (withComputer) {
    await store.add(name: 'Media server', address: 'media-server', port: 47823, code: 'K7QM-2HXP-9RTD-4WVA');
    await store.add(name: 'Windows VM', address: 'windows-vm', port: 47823, code: 'K7QM-2HXP-9RTD-4WVA');
    await store.select(store.computers.first.id);
  }
  final theme = ThemeSettings(MemoryStorage());
  await theme.setMode(mode);
  await theme.setButtonLabels(labels);
  await tester.pumpWidget(RepaintBoundary(
    key: _frame,
    child: MediaFloRemoteApp(
      computers: store,
      themeSettings: theme,
      fontFallback: const ['Fallback'],
      connectionFor: (computer) => RemoteConnection(
        computer,
        api: RemoteApi(computer, client: MockClient((r) async {
          final action = r.method == 'POST' ? (jsonDecode(r.body) as Map)['action'] : null;
          if (action == 'browse') return _json(sampleListing);
          if (action == 'file_details') return _json(sampleFileDetails);
          if (action == 'files_review') return _json(sampleReview);
          if (action == 'file_frame') return _json(sampleFrame);
          if (action == 'flow') return _json(sampleFlow);
          if (action == 'apply') {
            final body = jsonDecode(r.body) as Map;
            applied.add(body);
            if (body['replace'] != true) return _json(sampleApplyConfirm);
          }
          if (action == 'batch_rename_preview') return _json(sampleRenamePreview(Map<String, Object?>.from(jsonDecode(r.body) as Map)));
          if (action != null) return _json({'ok': true, 'message': ''});
          return _json(sampleStateRich);
        })),
      )..refresh(),
    ),
  ));
  await _settle(tester);
}

void main() {
  setUpAll(_loadFonts);

  for (final mode in [ThemeMode.light, ThemeMode.dark]) {
    final suffix = mode.name;

    testWidgets('automation $suffix', (tester) async {
      await _app(tester, mode);
      await _save(tester, '1-automation-$suffix');
    });

    testWidgets('file list $suffix', (tester) async {
      await _app(tester, mode);
      await tester.tap(find.textContaining('File queue'));
      await _settle(tester);
      await tester.tap(find.byType(Checkbox).at(1));
      await tester.pump();
      await tester.tap(find.byType(Checkbox).at(2));
      await _save(tester, '2-files-$suffix');
    });

    testWidgets('apply asks before replacing $suffix', (tester) async {
      applied.clear();
      await _app(tester, mode);
      await tester.tap(find.textContaining('File queue'));
      await _settle(tester);
      await tester.tap(find.byType(Checkbox).at(1));
      await tester.pump();
      await tester.tap(find.text('Apply').last);
      await _settle(tester);
      await tester.tap(find.widgetWithText(MfButton, 'Apply').last);
      await _settle(tester);
      await _save(tester, '2-files-replace-$suffix');
      // Replacing is held down to confirm: a tap does nothing, a long hold replaces.
      await tester.tap(find.byKey(const Key('holdConfirm')));
      await _settle(tester);
      expect(find.byKey(const Key('holdConfirm')), findsOneWidget);
      final hold = await tester.startGesture(tester.getCenter(find.byKey(const Key('holdConfirm'))));
      await tester.pump(const Duration(milliseconds: 500));
      await _save(tester, '2-files-replace-hold-$suffix');
      await tester.pump(const Duration(milliseconds: 600));
      await hold.up();
      await _settle(tester);
      expect([for (final a in applied) a['replace']], [null, true]);
    });

    testWidgets('file queue filters and search $suffix', (tester) async {
      await _app(tester, mode);
      await tester.tap(find.textContaining('File queue'));
      await _settle(tester);
      await tester.tap(find.byKey(const Key('filter-unmatched')));
      await _settle(tester);
      expect(find.text('movie_final_v2.mp4'), findsOneWidget);
      expect(find.text('Firefly - S01E02 - The Train Job.mkv'), findsNothing);
      await tester.tap(find.byKey(const Key('filter-all')));
      await tester.enterText(find.byKey(const Key('fileSearch')), 'dune');
      await _settle(tester);
      expect(find.text('Dune (2021).mkv'), findsOneWidget);
      expect(find.text('movie_final_v2.mp4'), findsNothing);
      await _save(tester, '2-files-search-$suffix');
    });

    testWidgets('file list icons only $suffix', (tester) async {
      await _app(tester, mode, labels: ButtonLabels.icons);
      await tester.tap(find.textContaining('File queue'));
      await _settle(tester);
      await tester.tap(find.byType(Checkbox).at(1));
      await _save(tester, '2-files-icons-$suffix');
    });

    testWidgets('plugins $suffix', (tester) async {
      await _app(tester, mode);
      await tester.tap(find.textContaining('Plugins'));
      await _save(tester, '3-plugins-$suffix');
    });

    testWidgets('plugin scrolled $suffix', (tester) async {
      await _app(tester, mode);
      await tester.tap(find.textContaining('Plugins'));
      await _settle(tester);
      await tester.drag(find.byType(ListView).last, const Offset(0, -520));
      await _save(tester, '4-plugin-$suffix');
    });

    testWidgets('add menu $suffix', (tester) async {
      await _app(tester, mode);
      await tester.tap(find.textContaining('Plugins'));
      await _settle(tester);
      await tester.tap(find.text('Add'));
      await _save(tester, '8-menu-$suffix');
    });

    testWidgets('picker $suffix', (tester) async {
      await _app(tester, mode, browse: true);
      await tester.tap(find.textContaining('Plugins'));
      await _settle(tester);
      await tester.tap(find.text('Add'));
      await _settle(tester);
      await tester.tap(find.text('Add videos'));
      await _save(tester, '9-picker-$suffix');
      await tester.tap(find.byType(DropdownField));
      await _save(tester, '9b-places-$suffix');
    });

    testWidgets('add computer $suffix', (tester) async {
      await _app(tester, mode);
      await tester.tap(find.text('Media server').first);
      await _settle(tester);
      await tester.tap(find.text('Add computer'));
      await _save(tester, '5-add-$suffix');
    });

    testWidgets('no computer $suffix', (tester) async {
      await _app(tester, mode, withComputer: false);
      await _save(tester, '6-empty-$suffix');
    });

    testWidgets('computer menu $suffix', (tester) async {
      await _app(tester, mode);
      await tester.tap(find.text('Media server').first);
      await _save(tester, '0-computers-$suffix');
    });

    testWidgets('icons only $suffix', (tester) async {
      await _app(tester, mode, labels: ButtonLabels.icons);
      await _save(tester, '10-icons-$suffix');
    });

    testWidgets('adaptive $suffix', (tester) async {
      await _app(tester, mode, labels: ButtonLabels.adaptive);
      await tester.tap(find.textContaining('File queue'));
      await _save(tester, '11-adaptive-$suffix');
    });

    testWidgets('courier folder $suffix', (tester) async {
      await _app(tester, mode);
      await tester.tap(find.textContaining('Plugins'));
      await _settle(tester);
      await tester.tap(find.text('Courier'));
      await _settle(tester);
      await _save(tester, '13-courier-$suffix');
      await tester.tap(find.text('Browse…'));
      await _save(tester, '14-server-folder-$suffix');
    });

    testWidgets('file page $suffix', (tester) async {
      await _app(tester, mode);
      await tester.tap(find.textContaining('File queue'));
      await _settle(tester);
      await tester.tap(find.text('Firefly - S01E02 - The Train Job.mkv'));
      await _save(tester, '15-file-$suffix');
      await tester.tap(find.text('Search again'));
      await _settle(tester);
      await tester.drag(find.byType(ListView).last, const Offset(0, -420));
      await _save(tester, '16-file-search-$suffix');
      // Fold Match and Changes, and open Metadata and Artwork.
      await tester.drag(find.byType(ListView).last, const Offset(0, 2000));
      await _settle(tester);
      await tester.tap(find.text('Match'));
      await _settle(tester);
      await tester.tap(find.text('What applying changes'));
      await _settle(tester);
      await _save(tester, '15b-file-folded-$suffix');
      await tester.tap(find.text('Metadata'));
      await _settle(tester);
      await tester.drag(find.byType(ListView).last, const Offset(0, -330));
      await _save(tester, '17-file-metadata-$suffix');
      await tester.tap(find.text('Metadata'));
      await _settle(tester);
      await tester.tap(find.text('Artwork'));
      await _settle(tester);
      await tester.drag(find.byType(ListView).last, const Offset(0, -330));
      await _save(tester, '18-file-artwork-$suffix');
      await tester.dragUntilVisible(find.text('Media server artwork'), find.byType(ListView).last, const Offset(0, -200));
      await _settle(tester);
      await tester.tap(find.text('Media server artwork'));
      await _settle(tester);
      await tester.drag(find.byType(ListView).last, const Offset(0, -300));
      await _save(tester, '18c-file-server-art-$suffix');
      await tester.dragUntilVisible(find.text('Grab frame…'), find.byType(ListView).last, const Offset(0, 200));
      await _settle(tester);
      await tester.tap(find.text('Grab frame…'));
      await _settle(tester);
      await _save(tester, '18b-frame-$suffix');
    });

    testWidgets('review matches $suffix', (tester) async {
      await _app(tester, mode);
      await tester.tap(find.textContaining('File queue'));
      await _settle(tester);
      await tester.tap(find.byType(Checkbox).at(3));
      await tester.tap(find.byType(Checkbox).at(4));
      await _settle(tester);
      await tester.tap(find.text('Match'));
      await _save(tester, '19-match-menu-$suffix');
      await tester.tap(find.text('Review matches…'));
      await _save(tester, '20-review-$suffix');
      await tester.tap(find.text('Use these'));
      await _settle(tester);
    });

    testWidgets('batch rename $suffix', (tester) async {
      await _app(tester, mode);
      await tester.tap(find.textContaining('File queue'));
      await _settle(tester);
      await tester.tap(find.byType(Checkbox).at(1));
      await tester.tap(find.byType(Checkbox).at(2));
      await _settle(tester);
      await tester.tap(find.text('Rename…'));
      await _save(tester, '21-rename-$suffix');
      expect(find.text('Firefly - S01E02.mkv'), findsOneWidget);
      expect(find.text('Firefly - S01E03.mkv'), findsOneWidget);
    });

    testWidgets('automationflo $suffix', (tester) async {
      await _app(tester, mode);
      // The way in: the AutomationFlo card on the Automation tab.
      await tester.ensureVisible(find.text('AutomationFlo'));
      await _settle(tester);
      await _save(tester, '22a-flow-entry-$suffix');
      await tester.tap(find.text('AutomationFlo'));
      await _settle(tester);
      // The first time, it says how to read it, until Got it.
      expect(find.byKey(const Key('flowHelpCard')), findsOneWidget);
      await _save(tester, '22h-flow-help-$suffix');
      await tester.tap(find.byKey(const Key('flowGotIt')));
      await _settle(tester);
      expect(find.byKey(const Key('flowHelpCard')), findsNothing);
      // Simplify on and off again: nothing in this sample is turned off, so every tile stays.
      await tester.tap(find.byKey(const Key('flowSimplify')));
      await _settle(tester);
      expect(find.text('Watch folders'), findsWidgets);
      await tester.tap(find.byKey(const Key('flowSimplify')));
      await _settle(tester);
      await _save(tester, '22-flow-$suffix');
      await tester.drag(find.byType(ListView).last, const Offset(0, -900));
      await _save(tester, '22b-flow-down-$suffix');
      await tester.drag(find.byType(ListView).last, const Offset(0, 2000));
      await _settle(tester);
      await tester.tap(find.text('Watch folders').first);
      await _settle(tester);
      await _save(tester, '22c-flow-card-$suffix');
      // A plugin's card: what it does and where it sends files.
      Navigator.of(tester.element(find.byType(BottomSheet))).pop();
      await _settle(tester);
      final courier = find.text('Uploads applied files to your server');
      await tester.scrollUntilVisible(courier, 200, scrollable: find.byType(Scrollable).first);
      await _settle(tester);
      await tester.tap(courier);
      await _settle(tester);
      await _save(tester, '22d-flow-plugin-$suffix');
    });

    testWidgets('computer gear menu $suffix', (tester) async {
      await _app(tester, mode);
      await tester.tap(find.byTooltip('This computer'));
      await _settle(tester);
      await tester.tap(find.text('Use its colors everywhere'));
      await _settle(tester);
      await tester.tap(find.byTooltip('This computer'));
      await _settle(tester);
      expect(find.byKey(const Key('holdConfirm')), findsNothing);
      await _save(tester, '8b-gear-$suffix');
    });

    testWidgets('app settings $suffix', (tester) async {
      await _app(tester, mode);
      await tester.tap(find.byTooltip('App settings'));
      await _save(tester, '7-settings-$suffix');
    });

    testWidgets('about $suffix', (tester) async {
      await _app(tester, mode);
      await tester.tap(find.byTooltip('App settings'));
      await _settle(tester);
      await tester.drag(find.byType(ListView).last, const Offset(0, -900));
      await _save(tester, '12-about-$suffix');
    });
  }
}
