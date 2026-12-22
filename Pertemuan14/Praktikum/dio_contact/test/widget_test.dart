import 'package:dio_contact/main.dart';
import 'package:dio_contact/view/screen/home_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('MyApp renders LoginPage when not logged in', (
    WidgetTester tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const MyApp());
    await tester.pumpAndSettle();

    expect(find.text('Login Page'), findsOneWidget);
    expect(find.text('Username'), findsOneWidget);
    expect(find.text('Password'), findsOneWidget);
    expect(find.text('Login'), findsOneWidget);
  });

  testWidgets('HomePage renders username, token, and Contacts API UI', (
    WidgetTester tester,
  ) async {
    SharedPreferences.setMockInitialValues({
      'loginStatus': true,
      'loginTime': DateTime.now().toString(),
      'username': 'ulbi',
      'token': 'sample_jwt_token',
    });

    await tester.pumpWidget(const MaterialApp(home: HomePage()));
    await tester.pumpAndSettle();

    expect(find.text('Contacts API'), findsOneWidget);
    expect(find.text('Login sebagai : ulbi'), findsOneWidget);
    expect(find.text('Token : sample_jwt_token'), findsOneWidget);
    expect(find.byIcon(Icons.logout), findsOneWidget);
    expect(find.text('POST'), findsOneWidget);
    expect(find.text('Refresh Data'), findsOneWidget);
    expect(find.text('Reset'), findsOneWidget);
    expect(find.text('List Contact'), findsOneWidget);
  });
}
