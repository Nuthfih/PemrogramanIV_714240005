import 'package:dio_contact/main.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('HomePage renders Contacts API UI', (WidgetTester tester) async {
    await tester.pumpWidget(const MyApp());

    expect(find.text('Contacts API'), findsOneWidget);
    expect(find.text('POST'), findsOneWidget);
    expect(find.text('Refresh Data'), findsOneWidget);
    expect(find.text('Reset'), findsOneWidget);
    expect(find.text('List Contact'), findsOneWidget);
  });
}
