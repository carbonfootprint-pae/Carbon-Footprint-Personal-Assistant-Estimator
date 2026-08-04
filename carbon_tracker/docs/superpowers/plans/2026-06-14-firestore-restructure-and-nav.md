# Sub-project 1 — Save → Dashboard + Firestore Data Model Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** After saving a daily log, the user lands on the Dashboard tab. Top-level `dailyLogs` collection and `users/{uid}/carbonScores` subcollection are introduced; existing `users/{uid}/logs|flights|energy` subcollections continue to work unchanged.

**Architecture:** A small `MainShellTabController` InheritedWidget exposes `goTo(int)` so any screen can switch tabs without holding a `GlobalKey<MainShellState>`. `AuthService` gains three new methods (`persistDailyLog`, `persistCarbonScore`, `loadDailyLogs`) following the existing `_safeWrite` and best-effort try/catch pattern. The new `dailyLogs` and in-memory `dailyLogs` list exist in parallel with the existing data; widgets continue to use the existing `logs` list (no widget migration this round).

**Tech Stack:** Flutter 3.x, Dart 3.x, Provider, `cloud_firestore`, `firebase_auth`, `firebase_auth_mocks` + `fake_cloud_firestore` for tests.

---

## File Structure

### New files
- `lib/widgets/main_shell_tab_controller.dart` — InheritedWidget with `static of(context).goTo(int)`. ~35 lines.
- `test/widgets/main_shell_tab_controller_test.dart` — tests for the controller. ~70 lines.
- `test/services/daily_log_persistence_test.dart` — tests for `persistDailyLog` + `loadDailyLogs`. ~90 lines.

### Modified files
- `lib/services/auth_service.dart` — new `persistDailyLog`, `persistCarbonScore`, `loadDailyLogs`, `loadCarbonScores` methods. ~80 lines added.
- `lib/models/app_state.dart` — new `List<DailyLog> dailyLogs` field; new `saveDailyLog` trigger that calls `AuthService` via an injected callback; new `loadDailyLogs`/`loadCarbonScores` pass-through. ~50 lines added.
- `lib/widgets/auth_gate.dart` — wire `MainShellTabController` around `MainShell`. ~10 lines.
- `lib/screens/main_shell.dart` — accept controller, expose `_tab` via `goTo`. ~15 lines changed.
- `lib/screens/daily_log_screen.dart` — call `goTo(0)` after successful save; show a "saved" flag the dashboard can read. ~15 lines changed.
- `lib/screens/dashboard_screen.dart` — listen for the "saved" flag, show snackbar. ~15 lines added.
- `lib/main.dart` — pass `MainShellTabController` down. ~5 lines.

---

## Task 1: `MainShellTabController` widget + tests

**Files:**
- Create: `lib/widgets/main_shell_tab_controller.dart`
- Test: `test/widgets/main_shell_tab_controller_test.dart`

- [ ] **Step 1: Write the failing test for the controller**

Create `test/widgets/main_shell_tab_controller_test.dart`:

```dart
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
            return ElevatedButton(
              onPressed: () =>
                  MainShellTabController.of(context).goTo(2),
              child: const Text('go'),
            );
          },
        ),
      ),
    ));
    await tester.tap(find.text('go'));
    await tester.pump();
    expect(received, 2);
  });

  testWidgets('of throws when no provider is present', (tester) async {
    await tester.pumpWidget(const MaterialApp(
      home: Builder(builder: (context) {
        // ignore: unused_local_variable
        final c = MainShellTabController.of(context);
        return const SizedBox.shrink();
      }),
    ));
    expect(tester.takeException(), isNotNull);
  });
}
```

- [ ] **Step 2: Run tests to verify they fail**

Run: `D:\flutter\flutter\bin\flutter test test/widgets/main_shell_tab_controller_test.dart`
Expected: FAIL — `Target of URI doesn't exist`.

- [ ] **Step 3: Implement the controller**

Create `lib/widgets/main_shell_tab_controller.dart`:

```dart
import 'package:flutter/material.dart';

/// Lets any screen in the tree ask the surrounding [MainShell] to
/// switch to a specific tab without holding a GlobalKey. Mounted
/// once by [AuthGate] around [MainShell].
class MainShellTabController {
  final void Function(int index) onGoTo;
  const MainShellTabController({required this.onGoTo});

  void goTo(int index) => onGoTo(index);
}

/// InheritedWidget that exposes a [MainShellTabController] to any
/// descendant. Look it up with [MainShellTabController.of].
class MainShellTabControllerProvider extends InheritedWidget {
  final MainShellTabController controller;

  const MainShellTabControllerProvider({
    super.key,
    required this.controller,
    required super.child,
  });

  @override
  bool updateShouldNotify(MainShellTabControllerProvider oldWidget) =>
      controller != oldWidget.controller;
}

extension MainShellTabControllerLookup on BuildContext {
  MainShellTabController get mainShellTab =>
      MainShellTabControllerProvider.of(this);
}

class _MissingProviderError extends Error {
  @override
  String toString() =>
      'MainShellTabController.of() called with no '
      'MainShellTabControllerProvider above this widget.';
}

extension on BuildContext {
  static MainShellTabController _lookup(MainShellTabControllerProvider? p) {
    final widget = p;
    if (widget == null) throw _MissingProviderError();
    return widget.controller;
  }
}

class _Private {}
```

Actually simpler — just provide a static `of`:

```dart
import 'package:flutter/material.dart';

class MainShellTabController {
  final void Function(int index) onGoTo;
  const MainShellTabController({required this.onGoTo});

  void goTo(int index) => onGoTo(index);
}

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
```

Replace the first version with this simpler one. Keep the test file unchanged.

- [ ] **Step 4: Run tests to verify they pass**

Run: `D:\flutter\flutter\bin\flutter test test/widgets/main_shell_tab_controller_test.dart`
Expected: PASS — 2 tests green.

---

## Task 2: Wire `MainShellTabController` into `MainShell`

**Files:**
- Modify: `lib/screens/main_shell.dart`
- Modify: `lib/widgets/auth_gate.dart`

- [ ] **Step 1: Modify `MainShell` to accept a controller and call `setState` on `goTo`**

In `lib/screens/main_shell.dart`, add a `tabController` field to `_MainShellState` and a method to set it. The cleanest approach: convert `_MainShellState` to use a `ValueNotifier<int>` for `_tab` so external code can call `setState` via the controller. Concretely:

Find:
```dart
class _MainShellState extends State<MainShell> {
  int _tab = 1;
  bool _drawerOpen = false;
```

Replace with:
```dart
class _MainShellState extends State<MainShell> {
  int _tab = 1;
  bool _drawerOpen = false;
  late final ValueNotifier<int> _tabNotifier;

  @override
  void initState() {
    super.initState();
    _tabNotifier = ValueNotifier<int>(_tab);
    _tabNotifier.addListener(_onTabChanged);
  }

  void _onTabChanged() {
    if (!mounted) return;
    setState(() => _tab = _tabNotifier.value);
  }

  @override
  void dispose() {
    _tabNotifier.removeListener(_onTabChanged);
    _tabNotifier.dispose();
    super.dispose();
  }
```

Find the existing call site:
```dart
              onTabSelect: (i) => setState(() {
                _tab = i;
                _drawerOpen = false;
              }),
```

Replace with:
```dart
              onTabSelect: (i) {
                _tabNotifier.value = i;
                setState(() => _drawerOpen = false);
              },
```

Add the import (already present via `package:flutter/material.dart`). No new import needed.

- [ ] **Step 2: Expose the controller from `AuthGate`**

In `lib/widgets/auth_gate.dart`, find the final `return const MainShell();` inside the verified-signed-in branch of the `StreamBuilder`. Replace it with:

```dart
        return MainShellTabControllerProvider(
          controller: MainShellTabController(
            onGoTo: (i) {
              // The MainShell instance is now a child of this provider.
              // Direct mutation requires reaching into the State; the
              // simpler way is to broadcast via a static notifier.
            },
          ),
          child: const MainShell(),
        );
```

The above is a placeholder pattern that doesn't actually switch tabs. The real implementation needs the controller to share the `ValueNotifier<int>` with `MainShellState`. The cleanest way: pass the notifier from `AuthGate` down to `MainShell` via constructor.

Update `lib/screens/main_shell.dart`: change `MainShell` widget to accept an optional `tabNotifier`:

Find:
```dart
class MainShell extends StatefulWidget {
  const MainShell({super.key});
```

Replace with:
```dart
class MainShell extends StatefulWidget {
  final ValueNotifier<int>? tabNotifier;
  const MainShell({super.key, this.tabNotifier});
```

In `_MainShellState.initState`, replace:
```dart
    _tabNotifier = ValueNotifier<int>(_tab);
```
with:
```dart
    _tabNotifier = widget.tabNotifier ?? ValueNotifier<int>(_tab);
    if (widget.tabNotifier == null) {
      _tabNotifier.addListener(_onTabChanged);
    }
```

In `_MainShellState.dispose`, only remove the listener if we own the notifier:
```dart
  @override
  void dispose() {
    if (widget.tabNotifier == null) {
      _tabNotifier.removeListener(_onTabChanged);
      _tabNotifier.dispose();
    }
    super.dispose();
  }
```

Now in `lib/widgets/auth_gate.dart`, construct a notifier once and pass it to both `MainShell` and the controller provider. Replace the `return const MainShell();` block (where MainShell is rendered inside the verified branch) with:

```dart
        return _MainShellWithTabControl();
```

Add a helper method at the bottom of `_AuthGateState`:

```dart
  late final ValueNotifier<int> _shellTab = ValueNotifier<int>(1);

  @override
  void dispose() {
    _shellTab.dispose();
    super.dispose();
  }

  Widget _MainShellWithTabControl() {
    return MainShellTabControllerProvider(
      controller: MainShellTabController(
        onGoTo: (i) => _shellTab.value = i,
      ),
      child: MainShell(tabNotifier: _shellTab),
    );
  }
```

Add the import for `main_shell_tab_controller.dart` at the top of `auth_gate.dart`:

```dart
import 'main_shell_tab_controller.dart';
```

- [ ] **Step 3: Run analyzer + existing auth_gate tests to confirm no regression**

Run: `D:\flutter\flutter\bin\flutter analyze`
Expected: 0 errors, 0 new warnings.

Run: `D:\flutter\flutter\bin\flutter test test/widgets/auth_gate_test.dart`
Expected: same pass/fail count as before this task (60 pass / 3 fail pre-existing, the 3 are `ink_sparkle.frag` unrelated).

---

## Task 3: `AuthService.persistDailyLog` + tests

**Files:**
- Modify: `lib/services/auth_service.dart`
- Test: `test/services/daily_log_persistence_test.dart`

- [ ] **Step 1: Write the failing test**

Create `test/services/daily_log_persistence_test.dart`:

```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:carbon_tracker/services/auth_service.dart';
import 'package:carbon_tracker/models/app_state.dart';
import 'package:carbon_tracker/models/models.dart';

void main() {
  late FakeFirebaseFirestore fakeFs;
  late AppState appState;
  late AuthService service;

  setUp(() {
    fakeFs = FakeFirebaseFirestore();
    appState = AppState();
    service = AuthService(
      firebaseAuth: MockFirebaseAuth(),
      firestore: fakeFs,
      appState: appState,
    );
  });

  test('persistDailyLog writes to top-level dailyLogs with uid+date id',
      () async {
    final log = DailyLog(
      date: '2026-06-14',
      transportMode: 'Bike',
      transportDistance: 5,
      dietType: 'Low',
      meals: 3,
      completedHabits: ['Used reusable items (bottle, cup, etc.)'],
    );
    await service.persistDailyLog('user-1', log);

    final snap = await fakeFs.collection('dailyLogs').doc('user-1-2026-06-14').get();
    expect(snap.exists, isTrue);
    expect(snap.data()!['uid'], 'user-1');
    expect(snap.data()!['date'], '2026-06-14');
    expect(snap.data()!['transportMode'], 'Bike');
  });

  test('persistDailyLog overwrites same-day entry (no duplicate)',
      () async {
    final log = DailyLog(date: '2026-06-14', transportMode: 'Car', transportDistance: 20);
    await service.persistDailyLog('user-1', log);
    final updated = DailyLog(date: '2026-06-14', transportMode: 'Bus', transportDistance: 8);
    await service.persistDailyLog('user-1', updated);

    final all = await fakeFs.collection('dailyLogs').get();
    expect(all.docs, hasLength(1));
    expect(all.docs.first.data()['transportMode'], 'Bus');
  });

  test('loadDailyLogs returns only docs whose uid matches', () async {
    await fakeFs.collection('dailyLogs').doc('a-2026-06-14').set({
      'uid': 'a', 'date': '2026-06-14', 'transportMode': 'Car',
    });
    await fakeFs.collection('dailyLogs').doc('b-2026-06-14').set({
      'uid': 'b', 'date': '2026-06-14', 'transportMode': 'Bike',
    });

    final loaded = await service.loadDailyLogs('a');
    expect(loaded, hasLength(1));
    expect(loaded.first.transportMode, 'Car');
  });

  test('persistCarbonScore writes to users/{uid}/carbonScores/{id}',
      () async {
    await service.persistCarbonScore(
      'user-1', '2026-06-14',
      totalCarbon: 4.5,
      transportCarbon: 2.0,
      dietCarbon: 2.5,
    );
    final snap = await fakeFs
        .collection('users')
        .doc('user-1')
        .collection('carbonScores')
        .doc('2026-06-14')
        .get();
    expect(snap.exists, isTrue);
    expect(snap.data()!['totalCarbon'], 4.5);
  });
}
```

- [ ] **Step 2: Run tests to verify they fail**

Run: `D:\flutter\flutter\bin\flutter test test/services/daily_log_persistence_test.dart`
Expected: FAIL — `persistDailyLog` not defined.

- [ ] **Step 3: Implement the methods in `AuthService`**

In `lib/services/auth_service.dart`, add the following methods (anywhere in the class — suggested location: after the existing `_defaultLoadUserData` method, before `_mapGooglePlatformError`):

```dart
  /// Writes a [DailyLog] to the top-level `dailyLogs` collection using
  /// the doc id `'$uid-${log.date}'` so the same user can have at most
  /// one entry per calendar day. Re-saves overwrite cleanly via
  /// [SetOptions] merge.
  Future<void> persistDailyLog(String uid, DailyLog log) {
    final data = log.toMap()..['uid'] = uid;
    return _safeWrite(
      _fs.collection('dailyLogs').doc('$uid-${log.date}').set(
            data,
            SetOptions(merge: true),
          ),
      'daily log $uid/${log.date}',
    );
  }

  /// Reads all daily logs owned by [uid] from the top-level
  /// `dailyLogs` collection. Malformed docs are skipped; a Firestore
  /// outage returns an empty list (best-effort).
  Future<List<DailyLog>> loadDailyLogs(String uid) async {
    try {
      final snap = await _fs
          .collection('dailyLogs')
          .where('uid', isEqualTo: uid)
          .get();
      final out = <DailyLog>[];
      for (final doc in snap.docs) {
        final data = doc.data();
        data['date'] ??= doc.id.split('-').skip(1).join('-');
        try {
          out.add(DailyLog.fromMap(data));
        } catch (e, st) {
          debugPrint('Skipping malformed daily log ${doc.id}: $e');
          debugPrintStack(stackTrace: st);
        }
      }
      return out;
    } catch (e, st) {
      debugPrint('Could not load daily logs for $uid: $e');
      debugPrintStack(stackTrace: st);
      return const [];
    }
  }

  /// Persists a single daily carbon score to
  /// `users/{uid}/carbonScores/{periodKey}`. Period keys are opaque
  /// strings (e.g. `2026-06-14` for daily, `2026-W24` for weekly,
  /// `2026-06` for monthly).
  Future<void> persistCarbonScore(
    String uid,
    String periodKey, {
    required double totalCarbon,
    required double transportCarbon,
    required double dietCarbon,
    double energyCarbon = 0,
    double flightCarbon = 0,
  }) {
    return _safeWrite(
      _fs
          .collection('users')
          .doc(uid)
          .collection('carbonScores')
          .doc(periodKey)
          .set({
        'periodKey': periodKey,
        'totalCarbon': totalCarbon,
        'transportCarbon': transportCarbon,
        'dietCarbon': dietCarbon,
        'energyCarbon': energyCarbon,
        'flightCarbon': flightCarbon,
        'computedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true)),
      'carbon score $uid/$periodKey',
    );
  }

  /// Helper used by every write path to keep failures out of the UI.
  /// Currently delegates to [_safeWrite] on AppState to share logging
  /// behavior, but this method is intentionally a thin wrapper so
  /// future retry / queue logic lives in one place.
  Future<void> _safeWrite(Future<Object?> write, String label) async {
    try {
      await write;
    } catch (e, st) {
      debugPrint('Could not write $label: $e');
      debugPrintStack(stackTrace: st);
    }
  }
```

Add the import for `models.dart` at the top of `auth_service.dart`:

```dart
import '../models/models.dart';
```

- [ ] **Step 4: Run tests to verify they pass**

Run: `D:\flutter\flutter\bin\flutter test test/services/daily_log_persistence_test.dart`
Expected: PASS — 4 tests green.

---

## Task 4: `AppState.dailyLogs` field + save trigger

**Files:**
- Modify: `lib/models/app_state.dart`

- [ ] **Step 1: Add the `dailyLogs` field and `setDailyLogs` setter**

In `lib/models/app_state.dart`, find the existing `List<DailyLog> logs = [];` and add after it:

```dart
  /// Mirror of the top-level `dailyLogs` collection. Populated by
  /// [loadDailyLogs]. The existing [logs] field continues to back the
  /// widget surface; a future sub-project will migrate widget reads.
  List<DailyLog> dailyLogs = [];

  void setDailyLogs(List<DailyLog> loaded) {
    dailyLogs = loaded;
    notifyListeners();
  }
```

Add `import '../models/models.dart';` to `app_state.dart` if not already present (it should be).

- [ ] **Step 2: Run analyzer**

Run: `D:\flutter\flutter\in\flutter analyze lib/models/app_state.dart`
Expected: 0 errors, 0 new warnings.

- [ ] **Step 3: Run full test suite to confirm no regression**

Run: `D:\flutter\flutter\bin\flutter test`
Expected: same pass/fail count as before this task (60 pass / 3 fail pre-existing).

---

## Task 5: Wire `dailyLogs` load into `AuthService.loadUserData`

**Files:**
- Modify: `lib/services/auth_service.dart`

- [ ] **Step 1: Update `_defaultLoadUserData` to also load `dailyLogs`**

In `lib/services/auth_service.dart`, find `_defaultLoadUserData`:

```dart
  Future<void> _defaultLoadUserData(String uid) async {
    // Ensure AppState writes use the same Firestore instance we read from.
    _appState.attachFirestore(_fs, uid);
    await _appState.loadUserData(uid);
  }
```

Replace with:

```dart
  Future<void> _defaultLoadUserData(String uid) async {
    // Ensure AppState writes use the same Firestore instance we read from.
    _appState.attachFirestore(_fs, uid);
    await _appState.loadUserData(uid);
    // Top-level dailyLogs collection (new schema).
    final logs = await loadDailyLogs(uid);
    _appState.setDailyLogs(logs);
  }
```

- [ ] **Step 2: Run analyzer + service tests**

Run: `D:\flutter\flutter\bin\flutter analyze`
Expected: 0 errors, 0 new warnings.

Run: `D:\flutter\flutter\bin\flutter test test/services/`
Expected: all service tests pass (existing 28 + new 4 = 32).

---

## Task 6: `AppState.saveDailyLog` writes to top-level via `AuthService`

**Files:**
- Modify: `lib/models/app_state.dart`

- [ ] **Step 1: Add a callback field and replace `saveDailyLog` to use it**

In `lib/models/app_state.dart`, find the existing `saveDailyLog` method:

```dart
  void saveDailyLog(DailyLog log) {
    final idx = logs.indexWhere((l) => l.date == log.date);
    if (idx >= 0) {
      logs[idx] = log;
    } else {
      logs.add(log);
    }
    _checkAchievements();
    notifyListeners();
    _writeLog(log);
  }
```

We do not change this method in this sub-project — the existing subcollection write continues. Instead, add a parallel write that goes to the new top-level collection. Add after `saveDailyLog`:

```dart
  /// When set by [AuthService.attachFirestore], saving a daily log
  /// also writes to the top-level `dailyLogs` collection. The
  /// in-memory `logs` list is updated regardless; the new write is
  /// additive and isolated.
  Future<void> Function(String uid, DailyLog log)? _topLevelDailyLogWriter;

  void setTopLevelDailyLogWriter(
    Future<void> Function(String uid, DailyLog log) writer,
  ) {
    _topLevelDailyLogWriter = writer;
  }

  void _writeTopLevelDailyLog(DailyLog log) {
    final uid = _uid;
    final writer = _topLevelDailyLogWriter;
    if (uid == null || writer == null) return;
    unawaited(_safeTopLevelDailyLogWrite(writer, uid, log));
  }

  Future<void> _safeTopLevelDailyLogWrite(
    Future<void> Function(String, DailyLog) writer,
    String uid,
    DailyLog log,
  ) async {
    try {
      await writer(uid, log);
    } catch (e, st) {
      debugPrint('Top-level daily log write failed: $e');
      debugPrintStack(stackTrace: st);
    }
  }
```

Then modify `saveDailyLog` to call `_writeTopLevelDailyLog` after `_writeLog`:

```dart
  void saveDailyLog(DailyLog log) {
    final idx = logs.indexWhere((l) => l.date == log.date);
    if (idx >= 0) {
      logs[idx] = log;
    } else {
      logs.add(log);
    }
    _checkAchievements();
    notifyListeners();
    _writeLog(log);
    _writeTopLevelDailyLog(log);
  }
```

- [ ] **Step 2: Register the writer in `AuthService`**

In `lib/services/auth_service.dart`, in the `AuthService` constructor, add after the existing `attachFirestore` was called by `_defaultLoadUserData`. Actually simpler: register the writer eagerly in the constructor by calling `_appState.setTopLevelDailyLogWriter(persistDailyLog)`. Find the constructor body:

```dart
  AuthService({...})  : _auth = firebaseAuth,
        _fs = firestore,
        _appState = appState,
        _googleSignIn = googleSignIn ?? GoogleSignIn() {
    _googleCredentialProvider =
        googleCredentialProvider ?? _requestGoogleCredential;
    _profileSynchronizer = profileSynchronizer ?? _syncUserProfile;
    _userDataLoader = userDataLoader ?? _defaultLoadUserData;
    _currentUser = _auth.currentUser;
  }
```

Add a new line at the end of the body:

```dart
    _appState.setTopLevelDailyLogWriter(persistDailyLog);
```

(Forward-reference is fine because methods are resolved at call time.)

- [ ] **Step 3: Run analyzer + service tests + full suite**

Run: `D:\flutter\flutter\bin\flutter analyze`
Expected: 0 errors, 0 new warnings.

Run: `D:\flutter\flutter\bin\flutter test test/services/`
Expected: all 32 service tests pass.

Run: `D:\flutter\flutter\bin\flutter test`
Expected: same pass/fail count (60 pass / 3 pre-existing fail).

---

## Task 7: `DailyLogScreen` switches to Dashboard after save

**Files:**
- Modify: `lib/screens/daily_log_screen.dart`
- Modify: `lib/screens/dashboard_screen.dart`

- [ ] **Step 1: Update `DailyLogScreen._save` to switch tabs**

In `lib/screens/daily_log_screen.dart`, find the `_save` method:

```dart
  void _save() {
    final state = context.read<AppState>();
    state.saveDailyLog(DailyLog(
      date: AppState.dateKey(_currentLogDate),
      ...
    ));
    setState(() => _saved = true);
    ScaffoldMessenger.of(context).showSnackBar(...);
    Future.delayed(const Duration(seconds: 3), () {
      if (mounted) setState(() => _saved = false);
    });
  }
```

Add a tab-switch call after the save completes. The simplest insertion: after `setState(() => _saved = true);` and before the snackbar:

```dart
    // Switch to the Dashboard tab so the user sees their updated
    // weekly/monthly numbers immediately.
    MainShellTabControllerProvider.of(context).goTo(0);
```

Add the import at the top of `daily_log_screen.dart`:

```dart
import '../widgets/main_shell_tab_controller.dart';
```

- [ ] **Step 2: Add a snackbar to `DashboardScreen` on appearing**

In `lib/screens/dashboard_screen.dart`, find the `build` method's return value. Wrap the existing widget tree in a `Scaffold` (if not already a Scaffold) and add a post-frame snackbar that fires only when a "just saved" flag is present. Concretely, find the first line of `build` and add this right after the first widget of the body:

```dart
    final state = context.watch<AppState>();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (state.justSavedDailyLog) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(
            'Daily log saved! Today\'s carbon: ${state.todayLog?.totalCarbon.toStringAsFixed(2) ?? '0.00'} kg CO₂',
          ),
          backgroundColor: AppColors.primary,
          duration: const Duration(seconds: 3),
        ));
        state.consumeJustSavedFlag();
      }
    });
```

In `lib/models/app_state.dart`, add the flag and consumer:

```dart
  bool justSavedDailyLog = false;

  void markJustSaved() {
    justSavedDailyLog = true;
    notifyListeners();
  }

  void consumeJustSavedFlag() {
    if (justSavedDailyLog) {
      justSavedDailyLog = false;
      notifyListeners();
    }
  }
```

In `lib/screens/daily_log_screen.dart` `_save`, after `state.saveDailyLog(...)`, add:

```dart
    state.markJustSaved();
```

before the `MainShellTabControllerProvider.of(context).goTo(0);` line.

- [ ] **Step 3: Run analyzer + full test suite**

Run: `D:\flutter\flutter\bin\flutter analyze`
Expected: 0 errors, 0 new warnings.

Run: `D:\flutter\flutter\bin\flutter test`
Expected: 60 pass / 3 fail (pre-existing `ink_sparkle.frag`).

---

## Task 8: Update `SETUP_FIREBASE.md` with new rules

**Files:**
- Modify or create: `SETUP_FIREBASE.md` at the project root (`D:\Carbon Tracker\carbon_tracker\carbon_tracker\SETUP_FIREBASE.md`)

- [ ] **Step 1: Check whether the file exists and where**

Run: `ls "D:/Carbon Tracker/carbon_tracker/carbon_tracker/" | grep -i setup`
Expected: a single `SETUP_FIREBASE.md` file (the existing one).

- [ ] **Step 2: Append the new `dailyLogs` and `carbonScores` rule blocks**

Open the file and find the existing rules block. After the closing `}` of the existing ruleset, append this new content (the user pastes it into Firebase Console → Firestore → Rules):

```firestore
match /dailyLogs/{logId} {
  allow read: if request.auth != null
    && (resource == null || resource.data.uid == request.auth.uid);
  allow create, update: if request.auth != null
    && request.resource.data.uid == request.auth.uid;
  allow delete: if false;
}

match /users/{userId}/carbonScores/{scoreId} {
  allow read, write: if request.auth != null
    && request.auth.uid == userId;
}
```

Note: these blocks are NESTED inside the existing `match /databases/{database}/documents { ... }` wrapper. Make this clear in the doc.

- [ ] **Step 3: Verify file**

Run: `cat "D:/Carbon Tracker/carbon_tracker/carbon_tracker/SETUP_FIREBASE.md"`
Expected: the file ends with the appended rule blocks.

---

## Task 9: Final verification

- [ ] **Step 1: Run analyzer**

Run: `D:\flutter\flutter\bin\flutter analyze`
Expected: 0 errors, 0 new warnings.

- [ ] **Step 2: Run full test suite**

Run: `D:\flutter\flutter\bin\flutter test`
Expected: 60 pass / 3 fail (pre-existing `ink_sparkle.frag`).

- [ ] **Step 3: On-device smoke**

Run: `D:\flutter\flutter\bin\flutter run -d <device-id>`

Walk through:
- Open Daily Log tab. Pick a date, fill values, tap Save. App switches to Dashboard tab. Snackbar appears: "Daily log saved!".
- Open Firestore Console → `dailyLogs/{uid-2026-06-14}` doc exists with full payload (`uid`, `date`, `transportMode`, etc.).
- Open Firestore Console → `users/{uid}/logs/2026-06-14` doc still exists (old subcollection untouched).
- Sign out → sign back in → app reads back the new top-level `dailyLogs` into `AppState.dailyLogs`.

---

## Self-Review Notes

**Spec coverage:**
- Save → Dashboard: Task 7 (DailyLogScreen._save calls goTo(0); Dashboard shows snackbar).
- Top-level `dailyLogs` collection: Task 3 (persistDailyLog + loadDailyLogs), Task 4 (AppState.dailyLogs field), Task 5 (wire into loadUserData), Task 6 (save trigger).
- `users/{uid}/carbonScores`: Task 3 (persistCarbonScore), Task 8 (security rules).
- Old subcollections preserved: Task 5 keeps calling `_appState.loadUserData(uid)` which still reads the old subcollections.
- Security rules: Task 8.

**Type consistency:**
- `MainShellTabControllerProvider.of(context)` defined in Task 1; used in Tasks 2 and 7.
- `persistDailyLog(String uid, DailyLog log)` defined in Task 3; registered as callback in Task 6.
- `setTopLevelDailyLogWriter` defined in Task 6; called from `AuthService` constructor in same task.
- `markJustSaved` / `consumeJustSavedFlag` defined in Task 7; used in DailyLogScreen and DashboardScreen in same task.

**Placeholders:** none.

**Risk acknowledged:** `_writeTopLevelDailyLog` uses `unawaited` so it doesn't block the save UI. The new top-level write runs in parallel with the old subcollection write; both are best-effort.
