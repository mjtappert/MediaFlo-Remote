import 'package:flutter_test/flutter_test.dart';
import 'package:mediaflo_remote/api/models.dart';
import 'package:mediaflo_remote/theme/mf_icon.dart';
import 'package:mediaflo_remote/theme/plugin_symbols_data.dart';

void main() {
  test('the app carries the symbols of the known plugins under the names MediaFlo gives them', () {
    for (final id in ['spindle', 'subtext', 'animematch', 'tme']) {
      expect(knownIcon('plugin-$id'), isTrue, reason: id);
      expect(pluginSymbols['plugin-$id'], contains('currentColor'));
    }
    // Courier uses a shared MediaFlo icon.
    expect(knownIcon('server'), isTrue);
    expect(knownIcon('plugin-unknown'), isFalse);
  });

  test('a symbol sent by the other computer is read with the panel', () {
    final panel = PluginPanel.fromJson({'id': 'x', 'name': 'X', 'icon': 'plugin-x', 'symbol': '<svg stroke="currentColor"/>'});
    expect(panel.icon, 'plugin-x');
    expect(panel.symbol, contains('currentColor'));
  });
}
