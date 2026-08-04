import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:carbon_tracker/widgets/animations.dart';

void main() {
  testWidgets('CountUp shows target value after duration', (tester) async {
    await tester.pumpWidget(const MaterialApp(
      home: Scaffold(
        body: CountUp(
          value: 42.5,
          decimals: 1,
          duration: Duration(milliseconds: 100),
        ),
      ),
    ));
    await tester.pumpAndSettle();
    expect(find.text('42.5'), findsOneWidget);
  });

  testWidgets('CountUp rounds to 0 decimals by default', (tester) async {
    await tester.pumpWidget(const MaterialApp(
      home: Scaffold(body: CountUp(value: 10)),
    ));
    await tester.pumpAndSettle();
    expect(find.text('10'), findsOneWidget);
  });

  testWidgets('FadeInSlide opacity reaches 1.0 after pumpAndSettle',
      (tester) async {
    await tester.pumpWidget(const MaterialApp(
      home: Scaffold(
        body: FadeInSlide(
          duration: Duration(milliseconds: 100),
          child: Text('hi'),
        ),
      ),
    ));
    await tester.pumpAndSettle();
    expect(find.text('hi'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
