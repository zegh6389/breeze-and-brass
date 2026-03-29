import 'package:flutter_test/flutter_test.dart';
import 'package:breeze_and_brass/main.dart';

void main() {
  testWidgets('App renders home screen', (WidgetTester tester) async {
    await tester.pumpWidget(const BreezeBrassApp());
    expect(find.text('🎷 BREEZE & BRASS'), findsOneWidget);
  });
}
