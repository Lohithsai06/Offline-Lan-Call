// This is a basic Flutter widget test.
//
// To perform an interaction with a widget in your test, use the WidgetTester
// utility in the flutter_test package. For example, you can send tap and scroll
// gestures. You can also use WidgetTester to find child widgets in the widget
// tree, read text, and verify that the values of widget properties are correct.

import 'package:flutter_test/flutter_test.dart';

import 'package:lan_call_app/main.dart';

void main() {
  testWidgets('App starts with LandingPage', (WidgetTester tester) async {
    // Build our app and trigger a frame.
    await tester.pumpWidget(const MyApp());

    // Verify that the app starts with the Landing Page
    expect(find.text('LAN Call App'), findsOneWidget);
    expect(find.text('Offline Audio & Video Calling'), findsOneWidget);
    
    // Verify that input fields are present
    expect(find.text('Your Name'), findsOneWidget);
    expect(find.text('Server IP Address'), findsOneWidget);
    
    // Verify that Connect button is present
    expect(find.text('Connect'), findsOneWidget);
  });
}
