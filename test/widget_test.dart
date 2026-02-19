import 'package:flutter_test/flutter_test.dart';

import 'package:whoop_app/main.dart';

void main() {
  testWidgets('App smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(const PulseTrackApp());
    await tester.pump();

    // Basic smoke test — app should render without crashing
    expect(find.byType(PulseTrackApp), findsOneWidget);
  });
}
