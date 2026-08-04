import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:carbon_tracker/widgets/firebase_setup_screen.dart';

void main() {
  testWidgets('renders the placeholder message', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: FirebaseSetupScreen()));
    expect(find.textContaining('Firebase is not configured'), findsOneWidget);
    expect(find.textContaining('SETUP_FIREBASE.md'), findsOneWidget);
  });
}
