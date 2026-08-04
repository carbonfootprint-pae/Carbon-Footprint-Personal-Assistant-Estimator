import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:carbon_tracker/widgets/main_shell_tab_controller.dart';

void main() {
  testWidgets('goTo dispatches to the registered listener', (tester) async {
    var received = -1;
    final controller = MainShellTabController(
      onGoTo: (i) => received = i,
    );
    await tester.pumpWidget(MaterialApp(
      home: MainShellTabControllerProvider(
        controller: controller,
        child: Builder(
          builder: (context) {
            return GestureDetector(
              onTap: () =>
                  MainShellTabControllerProvider.of(context).goTo(2),
              child: const Text('go'),
            );
          },
        ),
      ),
    ));
    await tester.tap(find.text('go'));
    await tester.pump();
    expect(received, 2);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('of throws when no provider is present', (tester) async {
    await tester.pumpWidget(MaterialApp(
      home: Builder(builder: (context) {
        // ignore: unused_local_variable
        final c = MainShellTabControllerProvider.of(context);
        return const SizedBox.shrink();
      }),
    ));
    expect(tester.takeException(), isNotNull);
  });
}
