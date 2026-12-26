import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mediaflo_remote/data/storage.dart';
import 'package:mediaflo_remote/state/theme_settings.dart';
import 'package:mediaflo_remote/theme/mf_colors.dart';
import 'package:mediaflo_remote/theme/mf_theme.dart';
import 'package:mediaflo_remote/theme/widgets.dart';
import 'package:mediaflo_remote/ui/common.dart';

Widget _host(ButtonLabels mode, double width, List<Widget> buttons) => MaterialApp(
      theme: buildMfTheme(MfColors.darkTheme),
      home: MfButtonLabels(
        mode: mode,
        child: Scaffold(body: Center(child: SizedBox(width: width, child: ButtonRow(children: buttons)))),
      ),
    );

final _row = [
  MfButton(label: 'Run now', icon: 'play', onPressed: () {}),
  MfButton(label: 'Pause automation', icon: 'pause', onPressed: () {}),
  MfButton(label: 'Look again', icon: 'search', onPressed: () {}),
];

void main() {
  testWidgets('Icons and labels shows every label', (tester) async {
    await tester.pumpWidget(_host(ButtonLabels.labels, 300, _row));
    expect(find.text('Pause automation'), findsOneWidget);
  });

  testWidgets('Icons only hides labels of buttons with icons, keeps them for screen readers and tooltips', (tester) async {
    await tester.pumpWidget(_host(ButtonLabels.icons, 900, [..._row, MfButton(label: 'Read disc', onPressed: () {})]));
    expect(find.text('Pause automation'), findsNothing);
    expect(find.byTooltip('Pause automation'), findsOneWidget);
    expect(find.bySemanticsLabel('Pause automation'), findsOneWidget);
    // A button without an icon keeps its text, as on the desktop.
    expect(find.text('Read disc'), findsOneWidget);
  });

  testWidgets('Adaptive keeps labels while the row fits on one line', (tester) async {
    await tester.pumpWidget(_host(ButtonLabels.adaptive, 900, _row));
    expect(find.text('Pause automation'), findsOneWidget);
    await tester.pumpWidget(_host(ButtonLabels.adaptive, 300, _row));
    expect(find.text('Pause automation'), findsNothing);
    expect(find.byTooltip('Pause automation'), findsOneWidget);
  });

  test('the choice is remembered', () async {
    final storage = MemoryStorage();
    final settings = ThemeSettings(storage);
    await settings.load();
    expect(settings.buttonLabels, ButtonLabels.labels);
    await settings.setButtonLabels(ButtonLabels.adaptive);
    final again = ThemeSettings(storage);
    await again.load();
    expect(again.buttonLabels, ButtonLabels.adaptive);
  });
}
