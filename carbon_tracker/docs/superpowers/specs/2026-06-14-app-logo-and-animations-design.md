# App Logo & Premium Animations — Design

## Context

The Carbon Footprint Estimator currently uses a 🌍 emoji as a stand-in logo across the splash, auth, verification, and onboarding screens. The app's identity, polish, and perceived quality all hinge on this first impression — and an emoji falls short. The user wants:

1. A custom logo that visually communicates "carbon tracking" without being literal-boring.
2. A "premium feel" — a coordinated set of subtle animations across key moments, not a chaotic barrage of motion.

This is purely a UI polish pass. No new dependencies. No backend changes. The work is scoped to the Flutter client.

## Decisions (from user)

- **Logo form:** Custom-painted Flutter icon (`CustomPainter`). Crisp at any size, theme-aware, animatable.
- **Icon metaphor:** A green leaf with a small "carbon atom" dot (orbital ring + nucleus) inside. Reads as "green = good" + "tracking emissions" without being a cliche globe.
- **Animation scope:** Targeted premium feel — splash, auth, transitions, buttons, save confirmations, and tab changes. Skip list items, sliders, and per-icon motion.
- **Motion style:** Soft, organic. 300-600ms durations. `Curves.easeOutCubic` and `Curves.easeInOutCubic`. No bouncy springs.

## Architecture

Four new files in `lib/widgets/`:

- **`app_logo.dart`** — `AppLogo` widget. `CustomPainter` draws a single bezier leaf filled with a green gradient and a small carbon-atom dot (one orbital ring + filled nucleus). Public API:
  - `AppLogo({double size = 96, LogoState state = LogoState.idle, Color? tint})`
  - `enum LogoState { idle, breathing, pulse, celebrate }`
  - `breathing`: 2.4s loop, scale 1.0→1.05→1.0, leaf only.
  - `pulse`: orbital ring rotates 360° per 4s, nucleus brightens 0.6→1.0→0.6. Used on splash.
  - `celebrate`: leaf scales 1.0→1.15 then settles back to 1.05; nucleus flashes gold→green over 600ms. Triggered on "Daily log saved" and "Flight added" successes.
  - Uses `SingleTickerProviderStateMixin` + `AnimationController` + `RepaintBoundary` so only the logo repaints.
  - Reusable everywhere; no business logic.

- **`animations.dart`** — small shared helpers:
  - `FadeInSlide({Duration delay, Duration duration, Widget child})` — wraps in `FadeTransition` + `SlideTransition` from `Offset(0, 0.05)`. Use for cards.
  - `StaggeredChildren({children, stagger = 50ms, baseDelay = 0})` — wraps a list of children with increasing delays.
  - `CountUp({double value, double from = 0, Duration duration = 600ms, TextStyle? style, String suffix = ''})` — animates a numeric value using `TweenAnimationBuilder<double>`. Use for carbon numbers, kg CO₂, percentages.
  - `PressScale({Widget child})` — `AnimatedScale` (1.0↔0.96) on tap-down/up via `GestureDetector` + state. Use for elevated buttons in Daily Log, Extra Inputs, Auth, Progress.

- **`page_transitions.dart`** — `fadeScaleRoute<T>(Widget page)` returns a `PageRouteBuilder` with `FadeTransition` (0→1) and `ScaleTransition` (0.98→1.0), 350ms `easeOutCubic`. Used by AuthGate for state changes between Splash/Auth/Onboarding/EmailVerification/MainShell.

- Theme update: `app_theme.dart` gets `pageTransitionsTheme: PageTransitionsTheme(builders: {TargetPlatform.android: FadeUpwardsPageTransitionsBuilder()})` so any future `Navigator.push` calls get a smooth transition by default.

## Files Modified

- `lib/widgets/splash_screen.dart` — replace emoji + `CircularProgressIndicator` with `AppLogo(state: LogoState.pulse)` + an `AnimatedRotation` orbital ring at 1.5x logo size, faded.
- `lib/screens/auth_screen.dart` — replace 🌍 emoji (line 120) with `AppLogo(state: LogoState.breathing, size: 56)`. Wrap the `_Card` in `FadeInSlide`.
- `lib/screens/onboarding_screen.dart` — replace emoji (find with grep) with `AppLogo` on each step header.
- `lib/screens/email_verification_screen.dart` — replace ✉️ (line 96) with `AppLogo(state: LogoState.idle, size: 80)` and a "📧" badge — or keep emoji if no logo. Decision: keep emoji (the screen is informational, logo isn't required).
- `lib/screens/daily_log_screen.dart`:
  - Wrap the three `_SectionCard` instances in `FadeInSlide` (stagger 60ms each).
  - Replace `ElevatedButton.icon` Save button with a `PressScale`-wrapped version that morphs to a checkmark on success via `AnimatedSwitcher`.
  - Carbon banner values: replace static `Text` with `CountUp` for the `kg CO₂` number.
- `lib/screens/extra_input_screen.dart`:
  - Wrap Energy + Flight cards in `FadeInSlide`.
  - Save Energy / Add Flight buttons: `PressScale` + `AnimatedSwitcher` morph to "Saved ✓" / "Flight Added!".
  - Carbon preview box: numeric values use `CountUp`.
- `lib/screens/progress_screen.dart`:
  - All numeric `Text` widgets (totalCarbon, weekly, monthly, percentages, streak, plastic totals) → `CountUp`.
  - Card entry: `FadeInSlide` on each major card.
  - Achievement tiles: subtle `AnimatedScale` 0.95→1.0 on first build if newly earned (driven by a list of "just unlocked" ids passed in).
- `lib/screens/main_shell.dart`:
  - Bottom nav indicator (already implicit in Material 3) confirmed.
  - `IndexedStack` + `AnimatedSwitcher` for body crossfade, 300ms. Existing implementation likely already uses `IndexedStack`; if so, just wrap the body in `AnimatedSwitcher`.
  - The app-bar leading or title shows `AppLogo(size: 32)` on the home tab (optional — only if it fits visually).
- `lib/widgets/auth_gate.dart`:
  - Replace direct widget returns with `Navigator.of(context).pushReplacement(fadeScaleRoute(...))` so screen changes get the fade+scale transition.
  - Show `AppLogo(state: LogoState.pulse, size: 64)` on the SplashScreen rendering here (not the splash widget's own logo, since SplashScreen has its own).

## Files Added

- `lib/widgets/app_logo.dart`
- `lib/widgets/animations.dart`
- `lib/widgets/page_transitions.dart`

## Tests

- `test/widgets/app_logo_test.dart`:
  - Renders without throwing.
  - `pumpAndSettle` does not produce an exception with `breathing` and `pulse` states.
  - `celebrate` state ends with the leaf at scale 1.05 (assert via `tester.getSize` of the `RepaintBoundary`).
- `test/widgets/animations_test.dart`:
  - `CountUp` displays the target value after duration.
  - `FadeInSlide` opacity goes 0→1 across `pumpAndSettle`.
  - `PressScale` scales down on pointer-down, back up on pointer-up.
- `test/widgets/page_transitions_test.dart`:
  - `fadeScaleRoute` builds without throwing; the page is reachable.

Existing tests that touch `pumpAndSettle` after navigating to AuthScreen (`auth_gate_test.dart`) must continue to pass — the new transition is inside a `PageRouteBuilder`, so existing `expect(find.byType(MainShell))` assertions work the same way once the route settles.

## Performance

- All animation controllers are tied to widget lifecycle (`SingleTickerProviderStateMixin`); no leaks.
- `AppLogo` is wrapped in `RepaintBoundary` so its repaints don't trigger ancestor rebuilds.
- `CountUp` uses `TweenAnimationBuilder`, which is implicit-animated and only triggers one rebuild per value change.
- `PageRouteBuilder` uses one `AnimationController` per route.
- No `setState` in animation callbacks.

## Out of Scope

- Adaptive launcher icon (separate raster export task)
- Lottie / Rive animations
- Sound effects
- Dark mode color tuning (current theme stays light)
- iOS-specific motion
- Parallax or scroll-driven animations

## Verification

1. `D:\flutter\flutter\bin\flutter analyze` — no new warnings.
2. `D:\flutter\flutter\bin\flutter test` — all new and existing tests pass.
3. `D:\flutter\flutter\bin\flutter run -d <device-id>`:
   - Splash: leaf scales softly, orbital ring rotates, fades to auth.
   - Auth: card fades in from below; logo breathes.
   - Auth → MainShell: smooth fade+scale.
   - Daily Log: section cards stagger in. Save button: press-down scale, then morphs to checkmark; carbon number in green banner counts up.
   - Extra Inputs: same card stagger; Save / Add buttons morph to success state.
   - Progress: numbers count up; cards fade in.
   - Tabs: crossfade on switch.

## Open Risks

- The `ink_sparkle.frag` test brittleness is pre-existing and unrelated; this design doesn't introduce new tests that depend on Material ripple rendering.
- The user's Android device may show subtle differences in animation timing (frame rate, reduced-motion setting). Acceptance: on a real device the animations must be visible but not janky.
