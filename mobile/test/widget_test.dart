import 'package:flutter_test/flutter_test.dart';

import 'package:taf_metar_mobile/main.dart';

void main() {
  testWidgets('App shows home title', (WidgetTester tester) async {
    await tester.pumpWidget(const TafMetarApp());
    await tester.pump();
    expect(find.text('航报通'), findsOneWidget);
  });
}
