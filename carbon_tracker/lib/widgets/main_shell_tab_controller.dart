import 'package:flutter/material.dart';

/// Lets any screen in the tree ask the surrounding [MainShell] to
/// switch to a specific tab without holding a [GlobalKey]. Mounted
/// once by [AuthGate] around [MainShell].
class MainShellTabController {
  final void Function(int index) onGoTo;
  const MainShellTabController({required this.onGoTo});

  void goTo(int index) => onGoTo(index);
}

/// InheritedWidget that exposes a [MainShellTabController] to any
/// descendant. Look it up with [MainShellTabControllerProvider.of].
class MainShellTabControllerProvider extends InheritedWidget {
  final MainShellTabController controller;

  const MainShellTabControllerProvider({
    super.key,
    required this.controller,
    required super.child,
  });

  static MainShellTabController of(BuildContext context) {
    final provider = context
        .dependOnInheritedWidgetOfExactType<MainShellTabControllerProvider>();
    assert(provider != null,
        'No MainShellTabControllerProvider found in context');
    return provider!.controller;
  }

  @override
  bool updateShouldNotify(MainShellTabControllerProvider oldWidget) =>
      controller != oldWidget.controller;
}
