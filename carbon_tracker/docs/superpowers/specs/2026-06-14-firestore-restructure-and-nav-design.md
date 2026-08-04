# Sub-project 1 — Save → Dashboard + Firestore Data Model

## Context

The user wants:

1. After saving a Daily Log, the user is taken to the Dashboard (currently tab 0 of MainShell).
2. The Firestore data model restructured to match the documented schema: top-level `dailyLogs`, top-level `achievements` (per-user, filtered by `uid`), top-level `chatMessages` (per-user), and `users/{uid}/carbonScores` subcollection.

This is the first of four sub-projects (1: navigation + Firestore, 2: Cloud Functions, 3: FCM, 4: Storage). Each gets its own spec/plan/build cycle. This spec covers **sub-project 1 only**. The existing `users/{uid}/logs`, `users/{uid}/flights`, `users/{uid}/energy` subcollections stay as-is and continue to work — no data loss.

## Decisions (from user)

- **Order:** Build all 4 sub-projects in this sequence (1, 2, 3, 4), with a stop after each for review.
- **Data layout:** `dailyLogs` is a top-level collection where each doc has a `uid` field. Achievements and chat messages follow the same top-level pattern (filtered by `uid`). Carbon scores live in `users/{uid}/carbonScores`.
- **Migration:** Keep old subcollections working; add new collections alongside. No one-time migration script.
- **Dashboard target:** Tab 0 (`DashboardScreen`). The current default tab is 1 (DailyLog) — `MainShell._tab` is exposed via a new public getter so `DailyLogScreen` can switch it.

## Architecture

### Navigation change

`MainShell` exposes a static helper (or a method on its state) to switch tabs from outside the widget tree. Simplest approach: a small inherited widget `MainShellTabController` that the gate mounts and screens can call `MainShellTabController.of(context).goTo(0)`. This avoids coupling screens to a global key.

`DailyLogScreen._save()` after successful save:
1. Calls `Navigator.popUntil` or simply calls the tab controller.
2. Shows a snackbar on the dashboard: "Daily log saved! Today's carbon: X kg CO₂".

### Firestore collection structure (new)

```
dailyLogs/{logId}              # top-level
  uid: string                  # owner
  date: "yyyy-MM-dd"           # one per user per day; unique on (uid, date)
  transportMode, transportDistance, dietType, meals, completedHabits,
  bottlesUsed, packagingUsed, bagsUsed, plasticFreeGoals,
  carbonFromTransport, carbonFromDiet, totalCarbon, plasticGrams,
  plasticAvoided, createdAt, updatedAt

users/{uid}/carbonScores/{scoreId}  # subcollection
  period: "daily" | "weekly" | "monthly"
  periodKey: "2026-06-14" | "2026-W24" | "2026-06"
  totalCarbon: number
  transportCarbon, dietCarbon, energyCarbon, flightCarbon: number
  computedAt: timestamp
```

We do not create `achievements` or `chatMessages` collections yet — they belong to sub-projects 2 and beyond. The spec names them so we know the target shape, but only `dailyLogs` and `carbonScores` are actually written this round.

### AppState changes

- `AppState.saveDailyLog(DailyLog log)` now writes to top-level `dailyLogs` (and keeps the in-memory `logs` list in sync). The doc id is generated client-side as `'$uid-$date'` to enforce one-per-day per-user.
- New `AppState.saveCarbonScore(...)` for `users/{uid}/carbonScores/{scoreId}`.
- `loadUserData(uid)` continues to read `users/{uid}/logs`, `flights`, `energy` (subcollections). It additionally reads top-level `dailyLogs` where `uid == user.uid` (Firestore `where('uid', '==', uid).get()`), populating `AppState.dailyLogs` (a new list).
- The existing `AppState.logs` (in-memory `List<DailyLog>`) is kept and still populated by the old subcollection reads. `dailyLogs` (new list) is populated by the new top-level reads. Both can coexist; widgets continue to use `logs` until a future sub-project migrates them.

### AuthService changes

- `persistDailyLog(uid, log)` writes to `dailyLogs` (top-level) using `'$uid-${log.date}'` as the doc id. Uses `set(merge: true)` so re-saves for the same date overwrite cleanly.
- `persistCarbonScore(uid, score)` writes to `users/{uid}/carbonScores/{scoreId}`.
- `loadDailyLogs(uid)` reads top-level `dailyLogs` where `uid == uid`.
- The existing `loadUserData(uid)` calls both old and new read paths; both failures are isolated (try/catch around each).

### Firestore security rules (new, added to existing)

```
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

The existing `users/{uid}` rules and subcollection rules from the previous sub-project stay in place.

### Files added

- `lib/widgets/main_shell_tab_controller.dart` — `InheritedWidget` exposing `goTo(int)`. ~30 lines.
- `test/widgets/main_shell_tab_controller_test.dart` — controller dispatches to consumer. ~50 lines.
- `test/services/daily_log_persistence_test.dart` — verifies `AuthService` writes to top-level `dailyLogs` with the right shape. ~80 lines.

### Files modified

- `lib/models/app_state.dart`:
  - Add `List<DailyLog> dailyLogs` field (new, top-level Firestore reads).
  - `saveDailyLog` triggers Firestore write via `AuthService` (or via a callback set by `AuthService`).
  - New `saveCarbonScore(period, periodKey, totals)`.
  - `loadUserData` calls the new `loadDailyLogs` and `loadCarbonScores` on AuthService, populates `dailyLogs`.
- `lib/services/auth_service.dart`:
  - New `persistDailyLog(uid, DailyLog log)` writing to `dailyLogs`.
  - New `persistCarbonScore(uid, ...)` writing to `users/{uid}/carbonScores`.
  - New `loadDailyLogs(uid)` reading `dailyLogs` where `uid == uid`.
  - `loadUserData` calls the new readers.
- `lib/widgets/auth_gate.dart`:
  - Wrap `MainShell` in a `MainShellTabController` (or pass a `GlobalKey`).
- `lib/screens/daily_log_screen.dart`:
  - After `_save()` succeeds, call `MainShellTabController.of(context).goTo(0)`.
- `lib/screens/main_shell.dart`:
  - Add `MainShellTabController.of(context)` provider; on `goTo(i)` setState `(_tab = i)`.
- `lib/main.dart`: no change (controller is inside `AuthGate`'s MainShell wrap).
- `lib/screens/dashboard_screen.dart`:
  - Show a snackbar/listener on appearing: if a `dailyLogSaved` signal was just set, show snackbar.
- `test/widgets/auth_gate_test.dart`:
  - Existing tests must still pass. The `MainShell` route still asserts `findsOneWidget` after `pumpAndSettle`.

## Tests

- `test/widgets/main_shell_tab_controller_test.dart`:
  - `goTo(0)` updates the underlying tab.
  - Without provider, throws `FlutterError` (loud failure).
- `test/services/daily_log_persistence_test.dart`:
  - `persistDailyLog` writes to `dailyLogs` collection with `uid`, `date`, and all DailyLog fields.
  - Re-saving the same `uid+date` overwrites the existing doc (not creates a duplicate).
  - `loadDailyLogs` returns only docs whose `uid` matches the requested user.

## Verification

1. `D:\flutter\flutter\bin\flutter analyze` — no new warnings.
2. `D:\flutter\flutter\bin\flutter test` — all tests pass. Net new tests: 3. Pre-existing 3 `ink_sparkle.frag` failures remain.
3. **On-device smoke**:
   - Log a daily entry → save → land on Dashboard tab with a snackbar.
   - Open Firestore Console → `dailyLogs/{uid-2026-06-14}` exists with the full payload.
   - Sign out → sign back in → the new top-level log is read back.
   - Open Settings → no errors.
4. **Firestore rules**: paste the new `dailyLogs` and `carbonScores` rules into the Firebase Console → Firestore → Rules. The user's project already has the prior `users/{uid}` rules. Both must coexist.

## Out of Scope (deferred to sub-projects 2-4)

- `achievements` and `chatMessages` collections (sub-project 2 with Cloud Functions).
- Server-side carbon calculation, achievement generation, AI chatbot, scheduled notifications (sub-project 2).
- FCM device registration and notification UI (sub-project 3).
- Storage uploads for profile pictures and achievement icons (sub-project 4).
- Migration of `users/{uid}/logs` to `dailyLogs` (deferred indefinitely — both work).

## Open Risks

- The DailyLog write to top-level `dailyLogs` happens **in parallel** with the existing subcollection write. The new list (`dailyLogs`) is what the dashboard would read; the old list (`logs`) is what widgets currently use. The widget surface area is intentionally NOT migrated this round — that belongs to a future cleanup. Net effect: data is persisted in both places, no widget reads change.
- A 5-document per-day race: if a user saves twice in the same day on slow network, the second write may use stale data. Acceptable; the spec only requires `set(merge: true)` overwrite.
