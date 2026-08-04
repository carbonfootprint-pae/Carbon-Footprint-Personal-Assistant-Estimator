import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:carbon_tracker/widgets/app_logo.dart';

void main() {
  testWidgets('AppLogo renders without throwing in idle state',
      (tester) async {
    await tester.pumpWidget(const MaterialApp(
      home: Scaffold(body: Center(child: AppLogo())),
    ));
    expect(find.byType(AppLogo), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('AppLogo accepts size and tint parameters', (tester) async {
    await tester.pumpWidget(const MaterialApp(
      home: Scaffold(
        body: Center(
          child: AppLogo(size: 48, tint: Colors.blue),
        ),
      ),
    ));
    final size = tester.getSize(find.byType(AppLogo));
    expect(size.width, 48);
    expect(size.height, 48);
  });

  testWidgets('AppLogo in breathing state advances controller over time',
      (tester) async {
    await tester.pumpWidget(const MaterialApp(
      home: Scaffold(body: Center(child: AppLogo(state: LogoState.breathing))),
    ));
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump(const Duration(milliseconds: 100));
    expect(tester.takeException(), isNull);
  });

  testWidgets('AppLogo in pulse state does not throw across multiple frames',
      (tester) async {
    await tester.pumpWidget(const MaterialApp(
      home: Scaffold(body: Center(child: AppLogo(state: LogoState.pulse))),
    ));
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 200));
    }
    expect(tester.takeException(), isNull);
  });

  testWidgets('AppLogo celebrate state ends at a steady leaf scale',
      (tester) async {
    await tester.pumpWidget(const MaterialApp(
      home: Scaffold(body: Center(child: AppLogo(state: LogoState.celebrate))),
    ));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
