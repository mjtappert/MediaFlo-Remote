import 'package:flutter_test/flutter_test.dart';
import 'package:mediaflo_remote/main.dart';

void main() {
  testWidgets('app starts', (tester) async {
    await tester.pumpWidget(const MediaFloRemoteApp());
    expect(find.text('MediaFlo Remote'), findsOneWidget);
  });
}
