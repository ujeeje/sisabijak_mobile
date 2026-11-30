import 'package:flutter_test/flutter_test.dart';
import 'package:sisabijak_mobile/main.dart';

void main() {
  testWidgets('SisaBijak app can be created', (WidgetTester tester) async {
    await tester.pumpWidget(const SisaBijakApp());

    expect(find.byType(SisaBijakApp), findsOneWidget);
  });
}
