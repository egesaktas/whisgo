import 'package:flutter_test/flutter_test.dart';
import 'package:whisgo/main.dart';

void main() {
  testWidgets('WhisgoApp starts', (WidgetTester tester) async {
    await tester.pumpWidget(const WhisgoApp());
    expect(find.text('Oda'), findsOneWidget);
  });
}
