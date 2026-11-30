import 'package:flutter_test/flutter_test.dart';

import 'package:sisabijak_mobile/main.dart';

void main() {
  testWidgets('SisaBijakApp renders smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(const SisaBijakApp());
    expect(find.byType(SisaBijakApp), findsOneWidget);
  });
}
