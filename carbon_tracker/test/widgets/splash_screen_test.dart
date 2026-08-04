import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:carbon_tracker/widgets/splash_screen.dart';
import 'package:carbon_tracker/widgets/app_badge.dart';

void main() {
  testWidgets('renders the app badge and a small loading indicator',
      (tester) async {
    await tester.pumpWidget(const MaterialApp(home: SplashScreen()));
    expect(find.byType(AppBadge), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
  });
}
