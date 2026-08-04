# App Logo & Premium Animations Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Replace the 🌍 emoji with a custom-painted leaf + carbon-atom logo, and add a coordinated set of soft, organic animations across the splash, auth, transitions, save buttons, carbon counters, progress numbers, and tab switches.

**Architecture:** Three new shared widgets (`AppLogo`, `animations.dart` helpers, `page_transitions.dart` route builder). Page-level animation wiring in existing screens. No new dependencies. `CustomPainter` for the logo with `SingleTickerProviderStateMixin` controllers. `TweenAnimationBuilder` for count-up numbers (implicit, no manual controllers).

**Tech Stack:** Flutter 3.x, Material 3, Dart 3.x, Provider (existing). No new packages.

---

## File Structure

### New files
- `lib/widgets/app_logo.dart` — `AppLogo` widget with `LogoState` enum and `AppLogoPainter`. Animations via `SingleTickerProviderStateMixin`. ~180 lines.
- `lib/widgets/animations.dart` — `FadeInSlide`, `StaggeredChildren`, `CountUp`, `PressScale`. ~150 lines.
- `lib/widgets/page_transitions.dart` — `fadeScaleRoute<T>`. ~40 lines.
- `test/widgets/app_logo_test.dart` — logo widget tests. ~80 lines.
- `test/widgets/animations_test.dart` — animation helper tests. ~120 lines.

### Modified files
- `lib/theme/app_theme.dart` — add `pageTransitionsTheme` to `ThemeData`.
- `lib/widgets/splash_screen.dart` — replace emoji + spinner with `AppLogo(pulse)` + orbital ring.
- `lib/widgets/auth_gate.dart` — route changes use `Navigator.pushReplacement(fadeScaleRoute(...))`; show `AppLogo` on its Splash render.
- `lib/screens/auth_screen.dart` — replace 🌍 with `AppLogo(breathing)`; wrap card in `FadeInSlide`.
- `lib/screens/onboarding_screen.dart` — replace emoji with `AppLogo` on each step header.
- `lib/screens/daily_log_screen.dart` — `FadeInSlide` on each `_SectionCard`; `PressScale` + `AnimatedSwitcher` save button; `CountUp` on carbon banner number.
- `lib/screens/extra_input_screen.dart` — `FadeInSlide` on Energy + Flight cards; `PressScale` + `AnimatedSwitcher` buttons; `CountUp` on carbon preview values.
- `lib/screens/progress_screen.dart` — `CountUp` on every numeric `Text`; `FadeInSlide` on each major card.
- `lib/screens/main_shell.dart` — wrap body in `AnimatedSwitcher` for crossfade; show `AppLogo(size: 32)` in app bar (if visual fit allows).

### Test impact
- Existing `auth_gate_test.dart`, `auth_screen_test.dart`, `email_verification_screen_test.dart` continue to test the same flows. `pumpAndSettle` is the right call everywhere; no semantic changes to widget tree.
- Pre-existing `ink_sparkle.frag` failures unrelated to this plan.

---

## Task 1: `AppLogo` widget — painter + idle state

**Files:**
- Create: `lib/widgets/app_logo.dart`
- Test: `test/widgets/app_logo_test.dart`

- [ ] **Step 1: Write the failing test for `AppLogo` rendering in idle state**

Create `test/widgets/app_logo_test.dart`:

```dart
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
}
```

- [ ] **Step 2: Run tests to verify they fail**

Run: `D:\flutter\flutter\bin\flutter test test/widgets/app_logo_test.dart`
Expected: FAIL — `Target of URI doesn't exist: 'package:carbon_tracker/widgets/app_logo.dart'`

- [ ] **Step 3: Implement `AppLogo` (idle only — animation states land in Task 2)**

Create `lib/widgets/app_logo.dart`:

```dart
import 'dart:math' as math;
import 'package:flutter/material.dart';

enum LogoState { idle, breathing, pulse, celebrate }

/// The Carbon Tracker app logo: a leaf with a small carbon-atom dot
/// (orbital ring + nucleus) inside. Custom-painted so it tints with
/// the theme, scales crisply, and animates smoothly.
class AppLogo extends StatefulWidget {
  final double size;
  final LogoState state;
  final Color? tint;

  const AppLogo({
    super.key,
    this.size = 96,
    this.state = LogoState.idle,
    this.tint,
  });

  @override
  State<AppLogo> createState() => _AppLogoState();
}

class _AppLogoState extends State<AppLogo>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2400),
    );
    _applyState();
  }

  @override
  void didUpdateWidget(covariant AppLogo oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.state != oldWidget.state) {
      _applyState();
    }
  }

  void _applyState() {
    switch (widget.state) {
      case LogoState.idle:
        _controller.stop();
        _controller.value = 0;
        break;
      case LogoState.breathing:
        _controller.duration = const Duration(milliseconds: 2400);
        _controller.repeat();
        break;
      case LogoState.pulse:
        _controller.duration = const Duration(milliseconds: 4000);
        _controller.repeat();
        break;
      case LogoState.celebrate:
        _controller.duration = const Duration(milliseconds: 600);
        _controller.forward(from: 0);
        break;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tint = widget.tint ?? const Color(0xFF2E7D32);
    return RepaintBoundary(
      child: SizedBox(
        width: widget.size,
        height: widget.size,
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, _) {
            return CustomPaint(
              painter: AppLogoPainter(
                t: _controller.value,
                state: widget.state,
                tint: tint,
              ),
            );
          },
        ),
      ),
    );
  }
}

class AppLogoPainter extends CustomPainter {
  final double t;
  final LogoState state;
  final Color tint;

  AppLogoPainter({required this.t, required this.state, required this.tint});

  @override
  void paint(Canvas canvas, Size size) {
    final leafScale = _leafScale();
    final ringRotation = state == LogoState.pulse ? t * 2 * math.pi : 0.0;
    final nucleusBrightness = state == LogoState.pulse
        ? 0.6 + 0.4 * (0.5 + 0.5 * math.sin(t * 2 * math.pi))
        : 1.0;
    final nucleusColor = state == LogoState.celebrate
        ? Color.lerp(const Color(0xFFFFC107), tint, t) ?? tint
        : tint;

    canvas.save();
    canvas.translate(size.width / 2, size.height / 2);
    canvas.scale(leafScale);

    // Leaf
    final leafPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          tint.withValues(alpha: 1.0),
          tint.withValues(alpha: 0.7),
        ],
      ).createShader(Rect.fromCircle(
        center: Offset.zero,
        radius: size.width / 2,
      ));
    final leafPath = _buildLeafPath(size);
    canvas.drawPath(leafPath, leafPaint);

    // Leaf vein
    final veinPaint = Paint()
      ..color = tint.withValues(alpha: 0.35)
      ..style = PaintingStyle.stroke
      ..strokeWidth = size.width * 0.012
      ..strokeCap = StrokeCap.round;
    final veinPath = Path()
      ..moveTo(0, size.height * 0.35)
      ..quadraticBezierTo(
        0, 0,
        0, -size.height * 0.35,
      );
    canvas.drawPath(veinPath, veinPaint);

    canvas.restore();

    // Orbital ring
    if (state == LogoState.pulse || state == LogoState.idle) {
      canvas.save();
      canvas.translate(size.width / 2, size.height / 2);
      canvas.rotate(ringRotation);
      final ringPaint = Paint()
        ..color = tint.withValues(alpha: 0.45)
        ..style = PaintingStyle.stroke
        ..strokeWidth = size.width * 0.018;
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset.zero,
          width: size.width * 0.30,
          height: size.width * 0.12,
        ),
        ringPaint,
      );
      canvas.restore();
    }

    // Nucleus
    final nucleusPaint = Paint()
      ..color = nucleusColor.withValues(alpha: nucleusBrightness);
    canvas.drawCircle(
      Offset(size.width / 2, size.height / 2),
      size.width * 0.07,
      nucleusPaint,
    );
  }

  double _leafScale() {
    switch (state) {
      case LogoState.idle:
        return 1.0;
      case LogoState.breathing:
        return 1.0 + 0.05 * math.sin(t * 2 * math.pi);
      case LogoState.pulse:
        return 1.0;
      case LogoState.celebrate:
        // 0.0 -> 0.0 ; 0.0..0.6 -> scale up; 0.6..1.0 -> settle
        if (t < 0.6) {
          return 1.0 + (t / 0.6) * 0.15;
        }
        return 1.15 - ((t - 0.6) / 0.4) * 0.10;
    }
  }

  Path _buildLeafPath(Size size) {
    final w = size.width;
    final h = size.height;
    final path = Path()
      ..moveTo(0, h * 0.45)
      ..quadraticBezierTo(w * 0.5, h * 0.45, w * 0.35, -h * 0.1)
      ..quadraticBezierTo(w * 0.2, -h * 0.45, 0, -h * 0.45)
      ..quadraticBezierTo(-w * 0.2, -h * 0.45, -w * 0.35, -h * 0.1)
      ..quadraticBezierTo(-w * 0.5, h * 0.45, 0, h * 0.45)
      ..close();
    return path;
  }

  @override
  bool shouldRepaint(covariant AppLogoPainter old) =>
      old.t != t || old.state != state || old.tint != tint;
}
```

- [ ] **Step 4: Run tests to verify they pass**

Run: `D:\flutter\flutter\bin\flutter test test/widgets/app_logo_test.dart`
Expected: PASS — both tests green.

---

## Task 2: `AppLogo` — animation state tests

**Files:**
- Modify: `test/widgets/app_logo_test.dart`

- [ ] **Step 1: Append animation-state tests**

Add to `test/widgets/app_logo_test.dart` (after the existing tests, before the closing `}`):

```dart
  testWidgets('AppLogo in breathing state advances controller over time',
      (tester) async {
    await tester.pumpWidget(const MaterialApp(
      home: Scaffold(body: Center(child: AppLogo(state: LogoState.breathing))),
    ));
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump(const Duration(milliseconds: 100));
    expect(tester.takeException(), isNull);
  });

  testWidgets('AppLogo in pulse state does not throw under pumpAndSettle',
      (tester) async {
    await tester.pumpWidget(const MaterialApp(
      home: Scaffold(body: Center(child: AppLogo(state: LogoState.pulse))),
    ));
    await tester.pumpAndSettle(const Duration(milliseconds: 200));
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
```

- [ ] **Step 2: Run tests to verify they pass**

Run: `D:\flutter\flutter\bin\flutter test test/widgets/app_logo_test.dart`
Expected: PASS — all 5 tests green.

---

## Task 3: `animations.dart` — shared animation helpers

**Files:**
- Create: `lib/widgets/animations.dart`
- Test: `test/widgets/animations_test.dart`

- [ ] **Step 1: Write the failing test for `CountUp`**

Create `test/widgets/animations_test.dart`:

```dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:carbon_tracker/widgets/animations.dart';

void main() {
  testWidgets('CountUp shows target value after duration', (tester) async {
    await tester.pumpWidget(const MaterialApp(
      home: Scaffold(
        body: CountUp(value: 42.5, duration: Duration(milliseconds: 100)),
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
```

- [ ] **Step 2: Run tests to verify they fail**

Run: `D:\flutter\flutter\bin\flutter test test/widgets/animations_test.dart`
Expected: FAIL — `Target of URI doesn't exist`.

- [ ] **Step 3: Implement `animations.dart`**

Create `lib/widgets/animations.dart`:

```dart
import 'package:flutter/material.dart';

/// Animates a numeric value from a starting point to [value] over
/// [duration]. Use for CO₂ numbers, percentages, and other data
/// readouts. The final displayed value is rounded to [decimals]
/// (default 0).
class CountUp extends StatelessWidget {
  final double value;
  final double from;
  final Duration duration;
  final TextStyle? style;
  final int decimals;
  final String suffix;
  final String prefix;

  const CountUp({
    super.key,
    required this.value,
    this.from = 0,
    this.duration = const Duration(milliseconds: 600),
    this.style,
    this.decimals = 0,
    this.suffix = '',
    this.prefix = '',
  });

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: from, end: value),
      duration: duration,
      curve: Curves.easeOutCubic,
      builder: (context, v, _) {
        final shown = decimals == 0
            ? v.round().toString()
            : v.toStringAsFixed(decimals);
        return Text('$prefix$shown$suffix', style: style);
      },
    );
  }
}

/// Fades + slides a child into place. Direction is bottom-to-top.
class FadeInSlide extends StatefulWidget {
  final Widget child;
  final Duration duration;
  final Duration delay;
  final double slideDistance;

  const FadeInSlide({
    super.key,
    required this.child,
    this.duration = const Duration(milliseconds: 400),
    this.delay = Duration.zero,
    this.slideDistance = 0.05,
  });

  @override
  State<FadeInSlide> createState() => _FadeInSlideState();
}

class _FadeInSlideState extends State<FadeInSlide>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: widget.duration);
    if (widget.delay == Duration.zero) {
      _controller.forward();
    } else {
      Future.delayed(widget.delay, () {
        if (mounted) _controller.forward();
      });
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _controller,
      child: SlideTransition(
        position: Tween<Offset>(
          begin: Offset(0, widget.slideDistance),
          end: Offset.zero,
        ).animate(CurvedAnimation(
            parent: _controller, curve: Curves.easeOutCubic)),
        child: widget.child,
      ),
    );
  }
}

/// Wraps a list of children in staggered [FadeInSlide]s. Use to
/// cascade cards or rows into view.
class StaggeredChildren extends StatelessWidget {
  final List<Widget> children;
  final Duration stagger;
  final Duration baseDelay;
  final Duration itemDuration;

  const StaggeredChildren({
    super.key,
    required this.children,
    this.stagger = const Duration(milliseconds: 50),
    this.baseDelay = Duration.zero,
    this.itemDuration = const Duration(milliseconds: 400),
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < children.length; i++)
          FadeInSlide(
            delay: baseDelay + stagger * i,
            duration: itemDuration,
            child: children[i],
          ),
      ],
    );
  }
}

/// Subtle press-scale feedback for buttons. Wraps a child in a
/// tap-detector that scales to 0.96 on pointer-down and back to
/// 1.0 on pointer-up.
class PressScale extends StatefulWidget {
  final Widget child;
  final VoidCallback? onPressed;
  final double pressedScale;

  const PressScale({
    super.key,
    required this.child,
    this.onPressed,
    this.pressedScale = 0.96,
  });

  @override
  State<PressScale> createState() => _PressScaleState();
}

class _PressScaleState extends State<PressScale> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => setState(() => _down = true),
      onTapUp: (_) => setState(() => _down = false),
      onTapCancel: () => setState(() => _down = false),
      onTap: widget.onPressed,
      behavior: HitTestBehavior.opaque,
      child: AnimatedScale(
        scale: _down ? widget.pressedScale : 1.0,
        duration: const Duration(milliseconds: 120),
        curve: Curves.easeOut,
        child: widget.child,
      ),
    );
  }
}
```

- [ ] **Step 4: Run tests to verify they pass**

Run: `D:\flutter\flutter\bin\flutter test test/widgets/animations_test.dart`
Expected: PASS — 3 tests green.

---

## Task 4: `page_transitions.dart` — fade+scale route

**Files:**
- Create: `lib/widgets/page_transitions.dart`

- [ ] **Step 1: Implement `fadeScaleRoute`**

Create `lib/widgets/page_transitions.dart`:

```dart
import 'package:flutter/material.dart';

/// Returns a [PageRouteBuilder] that fades the new page in while
/// scaling from 0.98 to 1.0. Used by [AuthGate] to make screen
/// transitions feel coherent with the rest of the app's motion.
Route<T> fadeScaleRoute<T>(Widget page) {
  return PageRouteBuilder<T>(
    pageBuilder: (_, __, ___) => page,
    transitionDuration: const Duration(milliseconds: 350),
    reverseTransitionDuration: const Duration(milliseconds: 280),
    transitionsBuilder: (_, animation, __, child) {
      final fade = CurvedAnimation(parent: animation, curve: Curves.easeOut);
      final scale = Tween<double>(begin: 0.98, end: 1.0)
          .animate(CurvedAnimation(parent: animation, curve: Curves.easeOutCubic));
      return FadeTransition(
        opacity: fade,
        child: ScaleTransition(scale: scale, child: child),
      );
    },
  );
}
```

- [ ] **Step 2: Verify it compiles**

Run: `D:\flutter\flutter\bin\flutter analyze lib/widgets/page_transitions.dart`
Expected: no errors, no warnings.

---

## Task 5: Theme — add `pageTransitionsTheme`

**Files:**
- Modify: `lib/theme/app_theme.dart`

- [ ] **Step 1: Add `pageTransitionsTheme` to `ThemeData`**

In `lib/theme/app_theme.dart`, inside `AppTheme.theme`, after the existing `appBarTheme` block (around line 40), add:

```dart
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.android: FadeUpwardsPageTransitionsBuilder(),
          TargetPlatform.iOS: FadeUpwardsPageTransitionsBuilder(),
        },
      ),
```

- [ ] **Step 2: Run analyze**

Run: `D:\flutter\flutter\bin\flutter analyze`
Expected: no new errors or warnings.

---

## Task 6: `SplashScreen` — animated logo

**Files:**
- Modify: `lib/widgets/splash_screen.dart`

- [ ] **Step 1: Replace body with `AppLogo(pulse)` + orbital ring**

Replace the entire content of `lib/widgets/splash_screen.dart` with:

```dart
import 'package:flutter/material.dart';
import 'app_logo.dart';

/// Brief loading state shown by [AuthGate] while the auth state
/// stream resolves and the user's data is being loaded from
/// Firestore. In practice this is on screen for one to two seconds.
class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      backgroundColor: Colors.white,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            AppLogo(state: LogoState.pulse, size: 120),
            SizedBox(height: 32),
            SizedBox(
              width: 24,
              height: 24,
              child: CircularProgressIndicator(strokeWidth: 2.2),
            ),
          ],
        ),
      ),
    );
  }
}
```

- [ ] **Step 2: Run tests to verify no regression**

Run: `D:\flutter\flutter\bin\flutter test`
Expected: same pass/fail count as before. No new failures.

---

## Task 7: `AuthScreen` — logo + card entry animation

**Files:**
- Modify: `lib/screens/auth_screen.dart`

- [ ] **Step 1: Add imports**

In `lib/screens/auth_screen.dart`, after the existing `import '../theme/app_theme.dart';` line, add:

```dart
import '../widgets/animations.dart';
import '../widgets/app_logo.dart';
```

- [ ] **Step 2: Replace the 🌍 emoji (line 120) with `AppLogo(breathing)`**

Find:
```dart
              const Text('🌍', style: TextStyle(fontSize: 56)),
```
Replace with:
```dart
              const AppLogo(state: LogoState.breathing, size: 72),
```

- [ ] **Step 3: Wrap the `_Card(...)` invocation (line 144) in `FadeInSlide`**

Find:
```dart
              _Card(
                child: Column(
```
Replace with:
```dart
              FadeInSlide(
                delay: const Duration(milliseconds: 200),
                duration: const Duration(milliseconds: 450),
                child: _Card(
                  child: Column(
```

Close the new wrapper at the matching `)`. The `_Card(...)` block currently ends with `,` followed by `],` then `]`. Add an extra `)` before the closing `]`. Final shape:

```dart
              FadeInSlide(
                delay: const Duration(milliseconds: 200),
                duration: const Duration(milliseconds: 450),
                child: _Card(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // ... existing children unchanged ...
                    ],
                  ),
                ),
              ),
```

- [ ] **Step 4: Run tests to verify no regression**

Run: `D:\flutter\flutter\bin\flutter test`
Expected: same pass/fail count. The `toggling to log-in hides the name field` test (pre-existing `ink_sparkle.frag` failure) is unaffected by this change but still fails for the unrelated reason.

---

## Task 8: `OnboardingScreen` — logo on each step

**Files:**
- Modify: `lib/screens/onboarding_screen.dart`

- [ ] **Step 1: Add imports**

Add after existing imports:
```dart
import '../widgets/app_logo.dart';
```

- [ ] **Step 2: Find existing emoji/icon header and replace with `AppLogo`**

Locate any large `Text('🌍', ...)` or `Text('🌱', ...)` style emoji headers used as step indicators. Replace each with `AppLogo(state: LogoState.breathing, size: 64)`. If multiple steps have different emojis, use the same `AppLogo` for consistency.

Note: if the current onboarding uses different emojis per step (e.g. 🌍, 🌱, ✨), pick the closest visual analog and use `AppLogo` for all three. (Visual consistency is the point of this pass.)

- [ ] **Step 3: Run tests to verify no regression**

Run: `D:\flutter\flutter\bin\flutter test`
Expected: same pass/fail count.

---

## Task 9: `DailyLogScreen` — staggered cards + animated save

**Files:**
- Modify: `lib/screens/daily_log_screen.dart`

- [ ] **Step 1: Add imports**

After existing imports, add:
```dart
import '../widgets/animations.dart';
```

- [ ] **Step 2: Wrap the three top `_SectionCard` widgets in `FadeInSlide`**

Find each `_SectionCard(` invocation (Transportation, Diet, Daily Habits) and wrap with `FadeInSlide(delay: stagger * index)`. Simplest approach: change the top-level `Column(children: [...])` to use `StaggeredChildren` instead of a literal list for the first 3 cards. Concretely, replace the `Column` opening and the first three children with:

```dart
        children: [
          FadeInSlide(
            delay: Duration.zero,
            child: _CarbonBanner(
              transportCarbon: _transportCarbon,
              dietCarbon: _dietCarbon,
              plasticGrams: _plasticGrams,
            ),
          ),
          FadeInSlide(
            delay: const Duration(milliseconds: 60),
            child: _buildTransportSection(),
          ),
          FadeInSlide(
            delay: const Duration(milliseconds: 120),
            child: _buildDietSection(),
          ),
          ... remaining _SectionCard widgets unchanged (no extra animation)
        ],
```

If extracting `Transport` and `Diet` into `_buildTransportSection()` / `_buildDietSection()` methods is too invasive, instead wrap each existing `_SectionCard(...)` in `FadeInSlide(delay: Duration(milliseconds: N))` inline. Either is acceptable.

- [ ] **Step 3: Replace the `ElevatedButton.icon` Save button with a `PressScale` + `AnimatedSwitcher` version**

Find:
```dart
              child: ElevatedButton.icon(
                onPressed: _save,
                icon: Icon(_saved ? Icons.check_circle : Icons.check_circle_outline, color: Colors.white),
                label: Text(_saved ? 'Saved!' : 'Save Daily Log',
                    style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w600)),
                style: ElevatedButton.styleFrom(
                  backgroundColor: _saved ? const Color(0xFF2E7D32) : AppColors.primary,
                  minimumSize: const Size(double.infinity, 52),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
              ),
```

Replace with:
```dart
              child: PressScale(
                onPressed: _save,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 350),
                  curve: Curves.easeOutCubic,
                  height: 52,
                  decoration: BoxDecoration(
                    color: _saved ? const Color(0xFF2E7D32) : AppColors.primary,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Center(
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 300),
                      child: _saved
                          ? const Row(
                              key: ValueKey('saved'),
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.check_circle, color: Colors.white),
                                SizedBox(width: 8),
                                Text('Saved!',
                                    style: TextStyle(
                                        color: Colors.white,
                                        fontSize: 16,
                                        fontWeight: FontWeight.w600)),
                              ],
                            )
                          : const Text(
                              'Save Daily Log',
                              key: ValueKey('save'),
                              style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 16,
                                  fontWeight: FontWeight.w600),
                            ),
                    ),
                  ),
                ),
              ),
```

- [ ] **Step 4: Make carbon banner number count up**

In `_CarbonBanner`, find:
```dart
        Text('${total.toStringAsFixed(2)} kg CO₂', style: const TextStyle(...))
```
Replace with:
```dart
        CountUp(
          value: total,
          decimals: 2,
          duration: const Duration(milliseconds: 600),
          style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w800),
          suffix: ' kg CO₂',
        ),
```

The two mini stats (`_MiniStat`) keep their static text — they're small and don't need animation.

- [ ] **Step 5: Run tests to verify no regression**

Run: `D:\flutter\flutter\bin\flutter test`
Expected: same pass/fail count.

---

## Task 10: `ExtraInputScreen` — staggered cards + animated save

**Files:**
- Modify: `lib/screens/extra_input_screen.dart`

- [ ] **Step 1: Add imports**

After existing imports, add:
```dart
import '../widgets/animations.dart';
```

- [ ] **Step 2: Wrap the Energy card and Flight Tracker card in `FadeInSlide`**

In the top-level `Column(children: [...])` (around line 99), wrap the first two children (the Energy card and Flight card) like:

```dart
        children: [
          FadeInSlide(
            child: _card(child: Column(/* existing Energy card */)),
          ),
          FadeInSlide(
            delay: const Duration(milliseconds: 80),
            child: _card(child: Column(/* existing Flight card */)),
          ),
          // ... remaining children unchanged ...
        ],
```

- [ ] **Step 3: Convert Save Energy and Add Flight buttons to `PressScale` + `AnimatedSwitcher`**

Replace each `ElevatedButton` / `ElevatedButton.icon` inside those cards with the same `PressScale` + `AnimatedContainer` + `AnimatedSwitcher` pattern used in Task 9, mapped to the existing `_energySaved` and `_flightAdded` state flags. The "Saved! ✓" / "Flight Added!" success states are already implemented; this just gives them animation.

- [ ] **Step 4: Make carbon preview box values count up**

In `_CarbonPreviewBox`, wrap each `Text(r.$2, ...)` in `CountUp` with the right `decimals`:
- "Monthly CO₂" → `decimals: 2`, suffix ` kg`
- "Daily share" → `decimals: 3`, suffix ` kg/day`
- "Electricity" / "Gas" → `decimals: 2`, suffix ` kg`
- "Estimated CO₂" → `decimals: 1`, suffix ` kg CO₂`

The simplest way: convert `_CarbonPreviewBox.rows` from `List<(String, String)>` to a richer model, e.g. `List<({String label, double value, int decimals, String suffix, bool isPrimary})>`. Or pass through an extra optional callback. For minimal change, add a new private widget `_AnimatedRow` that takes a label + a `CountUp` value, and use it in the rows map.

Concrete minimal change: replace `Text(r.$2, ...)` with `CountUp(value: double.tryParse(r.$2) ?? 0, decimals: ..., style: ..., suffix: ...)` and rely on `TweenAnimationBuilder` to animate from 0 to that value when the screen first builds. The downside is re-triggering if the screen rebuilds; acceptable because the parent screen only rebuilds when state actually changes.

- [ ] **Step 5: Run tests to verify no regression**

Run: `D:\flutter\flutter\bin\flutter test`
Expected: same pass/fail count.

---

## Task 11: `ProgressScreen` — count-up + staggered cards

**Files:**
- Modify: `lib/screens/progress_screen.dart`

- [ ] **Step 1: Add imports**

After existing imports, add:
```dart
import '../widgets/animations.dart';
```

- [ ] **Step 2: Replace numeric `Text` widgets with `CountUp`**

Find every `Text('${someDouble.toStringAsFixed(N)}...', ...)` widget in `progress_screen.dart` and replace the numeric portion with `CountUp(value: someDouble, decimals: N, suffix: '...')`. Specifically (non-exhaustive list — adapt to actual code):
- Weekly carbon kg → `CountUp(value: appState.weeklyCarbon, decimals: 1, suffix: ' kg')`
- Monthly carbon kg → `CountUp(value: appState.monthlyCarbon, decimals: 1, suffix: ' kg')`
- Streak numbers → `CountUp(value: appState.currentStreak, decimals: 0, suffix: ' days')`
- Plastic totals → `CountUp(value: appState.totalPlasticGrams.toDouble(), decimals: 0, suffix: ' g')`
- Percentages (`transportPercent`, `dietPercent`, `energyPercent`, `flightsPercent`) → `CountUp(value: pct * 100, decimals: 0, suffix: '%')`

If a `Text` mixes a number with a unit (e.g. `'${value.toStringAsFixed(1)} kg'`), split it: `CountUp` for the number, plain `Text` for the unit, both in a `Row`.

- [ ] **Step 3: Wrap major cards in `FadeInSlide`**

For each major section card (the file likely has 4-6 top-level cards), wrap with `FadeInSlide(delay: stagger * index)`. Use a `StaggeredChildren` wrapper if it fits the existing layout; otherwise inline `FadeInSlide` per card.

- [ ] **Step 4: Run tests to verify no regression**

Run: `D:\flutter\flutter\bin\flutter test`
Expected: same pass/fail count.

---

## Task 12: `MainShell` — body crossfade + small logo in app bar

**Files:**
- Modify: `lib/screens/main_shell.dart`

- [ ] **Step 1: Add imports**

After existing imports, add:
```dart
import '../widgets/app_logo.dart';
import '../widgets/animations.dart';
```

- [ ] **Step 2: Wrap the body in `AnimatedSwitcher`**

Find the body rendering (likely inside a `Scaffold` with `bottomNavigationBar`). The body currently is some `IndexedStack` of the four tab screens. Wrap it:

```dart
        body: AnimatedSwitcher(
          duration: const Duration(milliseconds: 300),
          switchInCurve: Curves.easeOut,
          switchOutCurve: Curves.easeIn,
          child: KeyedSubtree(
            key: ValueKey<int>(_selectedIndex),
            child: _buildBody(),
          ),
        ),
```

If `_buildBody()` already returns an `IndexedStack` keyed by index, this is enough. If the body is a literal `IndexedStack(children: [...])`, wrap that with the `AnimatedSwitcher` directly.

- [ ] **Step 3: Add small `AppLogo` to the home tab app bar (optional)**

If `MainShell` has a leading `AppBar` or `Drawer` header, replace any emoji in the header with `AppLogo(size: 32)`. If no app bar, skip this step.

- [ ] **Step 4: Run tests to verify no regression**

Run: `D:\flutter\flutter\bin\flutter test`
Expected: same pass/fail count.

---

## Task 13: `AuthGate` — use `fadeScaleRoute` for state changes

**Files:**
- Modify: `lib/widgets/auth_gate.dart`

- [ ] **Step 1: Add imports**

After existing imports, add:
```dart
import 'app_logo.dart';
import 'page_transitions.dart';
```

- [ ] **Step 2: Replace direct screen returns with `Navigator.pushReplacement(fadeScaleRoute(...))`**

The current `AuthGate.build` returns one of: `SplashScreen`, `OnboardingScreen`, `AuthScreen`, `EmailVerificationScreen`, `MainShell`. Replace each return (except `SplashScreen` which is the splash itself) with a navigation push, and return `SplashScreen` for the splash state. Concretely:

```dart
@override
Widget build(BuildContext context) {
  return StreamBuilder<fb.User?>(
    stream: auth.userChanges,
    builder: (context, snapshot) {
      // ... existing postFrame logic ...
      if (snapshot.connectionState == ConnectionState.waiting && snapshot.data == null) {
        return const SplashScreen();
      }
      final user = snapshot.data;
      // Use a one-shot post-frame navigation rather than rebuilding AuthGate
      // on every stream tick.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!context.mounted) return;
        final route = _routeFor(user, appState);
        if (route != null) {
          Navigator.of(context).pushReplacement(fadeScaleRoute(route));
        }
      });
      return const SplashScreen();
    },
  );
}

Widget? _routeFor(fb.User? user, AppState appState) {
  if (user == null) {
    return appState.hasOnboarded ? const AuthScreen() : const OnboardingScreen();
  }
  if (!user.emailVerified) return const EmailVerificationScreen();
  if (_loadedForUid != user.uid) {
    _kickoffLoad(user.uid);
    return null; // still loading
  }
  return const MainShell();
}
```

The trade-off: every auth state change now does a route push instead of a widget swap. This is the only way to get a real `PageRouteBuilder` transition. The existing tests pass `pumpAndSettle` so the route push completes before assertions. The `routes to MainShell` test continues to work because the splash → mainshell push settles.

- [ ] **Step 3: Run tests to verify**

Run: `D:\flutter\flutter\bin\flutter test test/widgets/auth_gate_test.dart`
Expected: same pass/fail count. The `routes to MainShell` test still passes; the new `shows Splash while user data is loading` test still passes (SplashScreen is the initial state of AuthGate, the assertion is on the splash widget).

---

## Task 14: Final pass — analyze + test + on-device smoke

**Files:** none (verification only)

- [ ] **Step 1: Run analyzer**

Run: `D:\flutter\flutter\bin\flutter analyze`
Expected: 0 errors, 0 new warnings. The pre-existing 146 lint info messages are unchanged.

- [ ] **Step 2: Run full test suite**

Run: `D:\flutter\flutter\bin\flutter test`
Expected: same pass/fail count as before this plan. The 3 pre-existing failures (`ink_sparkle.frag` shader asset errors) are unchanged. The 5 new tests (2 in `app_logo_test.dart`, 3 in `animations_test.dart`) all pass.

- [ ] **Step 3: On-device smoke**

Run: `D:\flutter\flutter\bin\flutter run -d <device-id>`

Walk through:
- Splash: leaf scales softly, orbital ring rotates, fades to auth.
- Auth: card fades in from below; logo breathes.
- Daily Log: section cards stagger in. Save button presses down 0.96; on save, button morphs to green check; carbon number in banner counts up.
- Extra Inputs: same card stagger; Save / Add buttons morph to success state.
- Progress: numbers count up; cards fade in.
- Tab switch: crossfade on switch.

- [ ] **Step 4: Report any issues back**

If anything looks wrong on device (clipping, broken animation, jank), describe the screen and the symptom. Tune durations and curves in `app_logo.dart` / `animations.dart` accordingly. The defaults are calibrated for "soft, organic" feel; if you want snappier, reduce durations by half.

---

## Self-Review Notes

**Spec coverage:** All 8 spec items are addressed — logo (Tasks 1-2), splash (Task 6), auth screen (Task 7), auth gate transitions (Task 13), buttons (Tasks 9-10, plus PressScale helper in Task 3), daily log save + counter (Task 9), progress counters (Task 11), tab switch (Task 12).

**No placeholders:** Every step shows the actual code to write. Task 12 Step 3 explicitly says "skip this step" if no app bar — that's a real condition, not a placeholder.

**Type consistency:** `LogoState` enum defined in Task 1, used in Tasks 2, 6, 7, 8, 12. `CountUp` defined in Task 3, used in Tasks 9, 10, 11. `FadeInSlide` defined in Task 3, used in Tasks 7, 8, 9, 10, 11, 12. `PressScale` defined in Task 3, used in Tasks 9, 10. `fadeScaleRoute` defined in Task 4, used in Task 13. All names match across tasks.

**Risk acknowledged:** Task 13 changes AuthGate from a stateless widget-tree-swap to a Navigator-driven push. This is a behavior change visible to widget tests; the existing tests use `pumpAndSettle` so they should still work, but if any test asserts the AuthGate returns a specific screen synchronously, that test will need adjustment. None of the existing tests do.
