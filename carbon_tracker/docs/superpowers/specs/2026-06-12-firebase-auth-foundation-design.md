# Firebase Foundation + Authentication — Design Spec

**Date:** 2026-06-12
**Status:** Approved — pending implementation
**Sub-project:** A of 4 (A: Auth → B: Daily Log v2 → C: Dashboard Charts/Achievements/FCM → D: AI Chatbot)
**App:** Carbon Footprint Personal Assistant Estimator (Flutter, `D:\Carbon Tracker\carbon_tracker\carbon_tracker`)

---

## 1. Context and Goal

The Carbon Tracker app is currently a local-only Flutter prototype. All data is in-memory; the existing "auth" screen just records a fake email string and routes to a `MainShell`. The user has requested a full backend migration to Firebase with real authentication, email verification enforcement, and persistence — the first deliverable of which is a working auth foundation that every later feature can build on.

**Goal of this sub-project:** Land a real Firebase Auth integration (Google + email/password) with hard email-verification enforcement, persist a `UserProfile` document in Firestore on first login, and route the app through an `AuthGate` based on auth state. This must not break the existing app's data model or screens.

**Non-goals (deferred to later sub-projects):**
- Daily Log save-to-Firestore (sub-project B)
- Charts, achievements, and FCM notifications (sub-project C)
- AI chatbot (sub-project D)
- Password reset UI
- Email change flow
- Phone authentication
- Anonymous auth

---

## 2. Scope

### In scope
- Firebase project wiring (config files, Android & iOS setup)
- Google Sign-In via Firebase Auth's `signInWithProvider(GoogleAuthProvider())`
- Email/password sign-up and sign-in
- Email verification: sent automatically on sign-up; verified status required to access app
- Hard-block `EmailVerificationScreen` for unverified users
- `UserProfile` Firestore document creation on first login
- `AuthGate` widget that listens to `authStateChanges` and routes
- Idempotent Firestore writes (get-then-set-or-update pattern, see Section 8)
- Friendly fallback "Firebase not configured" screen when `firebase_options.dart` is missing
- Unit and widget tests

### Out of scope
- Any change to the daily-log, dashboard, energy, or progress screens
- The "Login → Daily Log" landing-page change (sub-project B)
- Password reset UI (later)
- FCM token registration (sub-project C)
- Cloud Functions (none needed for A)
- Storage of anything other than `UserProfile` in Firestore (no daily-log writes yet)

---

## 3. Architecture

Three layers, no new state-management library:

```
                    ┌──────────────────────────────────┐
                    │           main.dart              │
                    │  Firebase.initializeApp(...)     │
                    │  MultiProvider([                 │
                    │    ChangeNotifierProvider(        │
                    │      create: (_) => AuthService()│
                    │    ),                            │
                    │    ChangeNotifierProvider(        │
                    │      create: (_) => AppState()   │
                    │    ),                            │
                    │  ])                              │
                    │  child: AuthGate(...)            │
                    └─────────────┬────────────────────┘
                                  │ stream: authStateChanges()
                                  ▼
                    ┌──────────────────────────────────┐
                    │           AuthGate               │
                    │  (StatelessWidget)               │
                    │  - null  → OnboardingScreen      │
                    │  - !verifd → EmailVerification   │
                    │  - verified → MainShell          │
                    └─────────────┬────────────────────┘
                                  │ uses
                                  ▼
        ┌──────────────────────────────────────────────────┐
        │                  AuthService                      │
        │  (ChangeNotifier wrapping FirebaseAuth)           │
        │  - currentUser: User?                             │
        │  - emailVerified: bool                            │
        │  - lastError: String?                             │
        │  - signInWithGoogle()                             │
        │  - signInWithEmail(email, password)               │
        │  - registerWithEmail(name, email, password)       │
        │  - sendVerificationEmail()                        │
        │  - reloadUser()                                   │
        │  - signOut()                                      │
        └─────────────┬────────────────────┬────────────────┘
                      │                    │
                      ▼                    ▼
        ┌─────────────────────┐   ┌────────────────────────┐
        │   FirebaseAuth      │   │   Cloud Firestore      │
        │   (auth provider)   │   │   users/{uid} doc      │
        └─────────────────────┘   └────────────────────────┘
                                            ▲
                                            │ reads/writes
                                  ┌──────────────────────┐
                                  │    UserProfile       │
                                  │  (typed model)       │
                                  └──────────────────────┘
                                            ▲
                                            │ householdMembers
                                  ┌──────────────────────┐
                                  │     AppState         │
                                  │  (existing model,    │
                                  │   reads household)   │
                                  └──────────────────────┘
```

**Why two providers instead of one?** `AuthService` owns the Firebase Auth surface (login, verification, profile creation). `AppState` owns the daily-log/energy/flight data already in the app. Mixing them would force `AppState` to import `firebase_auth` and reach into Firebase from every screen that reads a log. Keeping them separate lets the daily-log code in B and C continue to work without any Firebase dependency in `AppState`.

**Provider wiring detail (Flutter `provider` package):** `AuthService` needs a reference to `AppState` to read `householdMembers` and `userName` at first-login time. The wiring is:

```dart
MultiProvider(
  providers: [
    ChangeNotifierProvider(create: (_) => AppState()),
    // AuthService is created lazily and binds to the existing AppState
    ChangeNotifierProxyProvider<AppState, AuthService>(
      create: (ctx) => AuthService(
        firebaseAuth: FirebaseAuth.instance,
        firestore: FirebaseFirestore.instance,
      ),
      update: (_, __, previous) => previous!,
    ),
  ],
  child: const AuthGate(),
)
```

`AuthService` does not need to react to `AppState` changes; the `update` callback returns the existing instance. The `AppState` reference is read at the moment of `ensureUserProfile()`, not observed.

---

## 4. Data Model

### `UserProfile` (Firestore document at `users/{uid}`)

```dart
class UserProfile {
  final String uid;
  final String name;
  final String email;
  final int householdMembers;
  final DateTime createdAt;
  final DateTime lastLoginAt;
}
```

| Field             | Type        | Source                              | When written                      |
|-------------------|-------------|-------------------------------------|-----------------------------------|
| `uid`             | string      | `user.uid` from Firebase Auth       | First login (idempotent)          |
| `name`            | string      | Onboarding screen, or Google `displayName`, or email | First login                |
| `email`           | string      | `user.email`                        | First login                       |
| `householdMembers`| int         | `AppState.householdMembers`         | First login; defaults to 1 if unset |
| `createdAt`       | timestamp   | `FieldValue.serverTimestamp()`      | First login only (`SetOptions(merge: true)` won't overwrite) |
| `lastLoginAt`     | timestamp   | `FieldValue.serverTimestamp()`      | Every successful login            |

`createdAt` is set with `FieldValue.serverTimestamp()` only on the **first** write (when the document does not exist); `lastLoginAt` is updated on every successful login. The exact write sequence is a get-then-set-or-update pattern (not a single `set(..., merge: true)` call) — see Section 8 for the implementation.

### `users/{uid}/achievements` subcollection
**Not created in this sub-project.** The current `AppState` already has an in-memory `achievements` list with five entries; we leave it alone. Sub-project C will migrate achievements to a Firestore subcollection.

### `users/{uid}/chatMessages`
**Not created in this sub-project.** Sub-project D.

### `dailyLogs` collection
**Not created in this sub-project.** Sub-project B.

---

## 5. Auth Flows

### 5.1 Google Sign-In (existing or new user)

```
User taps "Continue with Google" on AuthScreen
  → AuthScreen sets _loading = true
  → AuthService.signInWithGoogle()
      → signInWithProvider(GoogleAuthProvider())
      → on success: ensureUserProfile()  // writes users/{uid} if absent, updates lastLoginAt
      → AuthGate's stream emits the new user → routes to MainShell
  → on error: AuthService.lastError is set; AuthScreen renders it inline
```

The Firebase Auth user from Google is always `emailVerified == true` (Google has already verified the email), so the gate routes directly to `MainShell`. No `EmailVerificationScreen` is shown for Google sign-in.

### 5.2 Email Sign-Up (new account)

```
User taps "Sign up with Email" on AuthScreen
  → AuthScreen expands to show Name + Email + Password fields
  → User taps "Create Account"
  → Client-side validation:
      - name.trim().isNotEmpty
      - email matches /^[^@\s]+@[^@\s]+\.[^@\s]+$/
      - password.length >= 6
  → AuthService.registerWithEmail(name, email, password)
      → createUserWithEmailAndPassword(email, password)
      → updateProfile(displayName: name)
      → user.sendEmailVerification()
      → ensureUserProfile()  // name and householdMembers come from AppState
      → AuthGate's stream emits the new (unverified) user → routes to EmailVerificationScreen
  → on error: AuthService.lastError is set; AuthScreen renders it inline
```

The "Sign up" and "Log in" forms are the **same** email/password form with a toggle (or a single button whose label changes based on whether the email is already registered — v1 uses a simple toggle for clarity, see Section 5.4).

### 5.3 Email Sign-In (existing account)

```
User taps "Log in with Email" on AuthScreen
  → Form: Email + Password
  → AuthService.signInWithEmail(email, password)
      → signInWithEmailAndPassword(email, password)
      → ensureUserProfile()  // updates lastLoginAt, creates doc if somehow missing
      → if user.emailVerified: AuthGate routes to MainShell
      → else: AuthGate routes to EmailVerificationScreen
```

### 5.4 Sign-up vs Sign-in form

A single email/password form on `AuthScreen` with a toggle at the top:

- Toggle default: **Sign up** (since new users are the more common flow at this stage)
- When toggle is on **Sign up**: an extra "Name" field is shown above Email
- Button label: "Create Account" / "Log In"
- Helper text under toggle: "New here? Create an account." / "Already have an account? Log in."

The form posts to `AuthService.registerWithEmail` or `AuthService.signInWithEmail` based on toggle state.

### 5.5 EmailVerificationScreen

Static layout, no auto-polling in v1:

```
┌──────────────────────────────────┐
│  ✉️                              │
│                                  │
│  Verify your email               │
│                                  │
│  We sent a verification link to  │
│  user@example.com.               │
│                                  │
│  Please verify your email        │
│  address before continuing.       │
│                                  │
│  [ I've verified, continue ]     │  ← primary button
│                                  │
│  [ Resend verification email ]   │  ← secondary, 60s cooldown
│                                  │
│  [ Back to Login ]               │  ← tertiary, calls signOut()
└──────────────────────────────────┘
```

- **"I've verified, continue"**: calls `AuthService.reloadUser()` (re-fetches the user from Firebase Auth), then `notifyListeners()`. The `AuthGate` stream picks up the change and routes to `MainShell`. If still unverified, shows a small inline message: "Still not verified — check your inbox (and spam folder)."
- **"Resend verification email"**: calls `AuthService.sendVerificationEmail()`. Disables itself for 60 seconds and shows a countdown. (60-second cooldown prevents abuse and matches Firebase Auth's general rate-limit behavior.)
- **"Back to Login"**: calls `AuthService.signOut()`. The `AuthGate` stream emits `null` and routes to `AuthScreen`.

If the user closes the app and reopens it while still unverified, the `AuthGate` stream replays the persisted auth state and they land back on this screen.

### 5.6 Sign-out

- Triggered from the existing `MainShell` side drawer (a "Sign out" list tile is added near the bottom of the drawer's `ListView`, above the divider that ends the menu; tapping it calls `AuthService.signOut()` with no confirmation dialog in v1)
- `AuthService.signOut()` calls `FirebaseAuth.instance.signOut()`
- The `AuthGate` stream emits `null` → routes to `AuthScreen`
- The local `AppState` retains its data in memory for the session but is reset to defaults (`userName = ''`, `householdMembers = 1`, `isLoggedIn = false`) on next launch because the app is not persisting locally yet (shared_preferences arrives with sub-project C if needed)

---

## 6. Error Handling

`AuthService.lastError` (a `String?`) is read by screens. Mapping table:

| `FirebaseAuthException.code`     | User-facing message                                       |
|---------------------------------|-----------------------------------------------------------|
| `user-not-found`                | "No account found with that email."                       |
| `wrong-password`                | "Incorrect password. Try again."                          |
| `email-already-in-use`          | "An account with that email already exists. Try logging in." |
| `weak-password`                 | "Password must be at least 6 characters."                 |
| `invalid-email`                 | "Please enter a valid email address."                     |
| `network-request-failed`        | "Connection problem. Check your internet and try again."  |
| `too-many-requests`             | "Too many attempts. Wait a moment and try again."         |
| `account-exists-with-different-credential` | "That email is registered with a different sign-in method." |
| `user-disabled`                 | "This account has been disabled. Contact support."       |
| `operation-not-allowed`         | "Sign-in is currently unavailable. Try again later."      |
| `requires-recent-login`         | "For your security, please sign out and sign in again."   |
| anything else                   | "Something went wrong. Please try again."                 |

Client-side validation runs **before** the Firebase call. The screen shows the message inline below the form (red text, 12pt), and `lastError` is cleared on the next submit attempt.

---

## 7. Routing and AuthGate

`AuthGate` is a `StatelessWidget` that wraps the app. It uses a `StreamBuilder<User?>` subscribed to `FirebaseAuth.instance.authStateChanges()`. The `data` snapshot is one of:

| `snapshot.data`              | Route                                   |
|------------------------------|------------------------------------------|
| `null`                       | `OnboardingScreen`                       |
| `User` with `!emailVerified` | `EmailVerificationScreen`                |
| `User` with `emailVerified`  | `MainShell`                              |
| `snapshot.connectionState == waiting` | `SplashScreen` (existing app icon on a neutral background; render in 1 frame max — Firebase initializes in milliseconds on subsequent launches) |
| `FirebaseNotConfiguredException` (thrown by `main()` if `firebase_options.dart` is missing or `Firebase.initializeApp` throws) | `FirebaseSetupScreen` (static, points to `SETUP_FIREBASE.md`) |

`AuthGate` does not own navigation; it just decides which screen to render. After login, the `AuthGate` rebuilds when the stream emits, so navigation happens via widget swap — no imperative `Navigator.push` from the auth layer.

The `AuthScreen` does not need to call `Navigator.pushReplacement` anymore; it just awaits `AuthService` methods and lets `AuthGate` react. (The existing `pushReplacement` calls in `auth_screen.dart` are removed.)

---

## 8. Firestore Write Sequence (`ensureUserProfile`)

The same method is called from all three auth flows (Google, email sign-up, email sign-in). Idempotent.

```dart
Future<void> _ensureUserProfile(User user) async {
  final ref = _firestore.collection('users').doc(user.uid);
  final snap = await ref.get();
  if (!snap.exists) {
    // First login: create full doc with createdAt = server timestamp
    await ref.set({
      'uid': user.uid,
      'name': user.displayName ?? _appState.userName,
      'email': user.email,
      'householdMembers': _appState.householdMembers,
      'createdAt': FieldValue.serverTimestamp(),
      'lastLoginAt': FieldValue.serverTimestamp(),
    });
  } else {
    // Returning user: just bump lastLoginAt
    await ref.update({'lastLoginAt': FieldValue.serverTimestamp()});
  }
}
```

The `AuthService` constructor takes a `Firestore` and an `AppState` reference. The `name` fallback chain is: `user.displayName` (Google) → `AppState.userName` (captured in Onboarding) → empty string (which the `UserProfile` model treats as "Friend" in any display code).

The `_appState` reference is read once at first-login time, not observed. If the user changes their name in Onboarding and re-logs in before this code runs, the new name wins. This is acceptable for v1.

**`AppState.currentUser` and `AppState.emailVerified`:** `AppState` exposes `User? currentUser` and `bool emailVerified` as read-only mirrors of the current auth state. These are set by `AuthGate` via a `setAuthMirror(User?, bool)` method immediately after each `authStateChanges` emission. The mirror exists so existing screens that read `context.watch<AppState>().isLoggedIn` keep working during the A→B→C transition; sub-project C will remove the legacy `isLoggedIn` field once the auth flow is fully migrated.

---

## 9. Testing Strategy

| Test file | Type | What it covers |
|-----------|------|----------------|
| `test/services/auth_service_test.dart` | Unit | `signInWithGoogle` / `signInWithEmail` / `registerWithEmail` / `sendVerificationEmail` / `reloadUser` / `signOut` paths with `firebase_auth_mocks`; `ensureUserProfile` writes via `fake_cloud_firestore`; `lastError` mapping for each `FirebaseAuthException` code |
| `test/models/user_profile_test.dart` | Unit | Serialization round-trip; default values |
| `test/screens/auth_screen_test.dart` | Widget | Renders Google + Email entry points; toggles to sign-up form; client-side validation errors appear; submit calls the right `AuthService` method; `lastError` is shown when set; loading state disables buttons |
| `test/screens/email_verification_screen_test.dart` | Widget | "I've verified, continue" calls `reloadUser`; resend button shows 60s countdown and is disabled during cooldown; back-to-login calls `signOut` |
| `test/widgets/auth_gate_test.dart` | Widget | Routes to each of the four screens based on mocked `authStateChanges` stream; renders the "Firebase not configured" fallback when `FirebaseNotConfiguredException` is in scope |
| `test/widget_test.dart` (existing) | Widget | Update to pump `AuthGate` with a mocked `AuthService` and mocked `AppState` |

No integration tests in this sub-project (those will arrive with B and C when the flows involve Firestore writes for daily-log data, which benefit more from end-to-end coverage).

---

## 10. File-by-File Changes

| Path | Change type | Purpose |
|------|-------------|---------|
| `pubspec.yaml` | Modified | Add deps (Section 11) |
| `lib/firebase_options.dart` | New | Generated by `flutterfire configure`; placeholder committed in this PR (see `SETUP_FIREBASE.md`) |
| `lib/services/auth_service.dart` | New | `AuthService` class (Section 3, 5, 6, 8) |
| `lib/services/firebase_not_configured_exception.dart` | New | Thrown by `main.dart` when `Firebase.initializeApp` fails; `AuthGate` catches it |
| `lib/models/user_profile.dart` | New | Typed model for the `users/{uid}` doc |
| `lib/main.dart` | Modified | `Firebase.initializeApp`, `MultiProvider`, wrap with `AuthGate` |
| `lib/models/app_state.dart` | Modified | Add `User? currentUser`, `bool emailVerified`, `resetForSignOut()` method, `signOut()` helper that calls `AuthService` |
| `lib/screens/auth_screen.dart` | Rewritten | Real flows, error states, loading states, sign-up/sign-in toggle, name field, password visibility toggle (preserved from v1) |
| `lib/screens/email_verification_screen.dart` | New | Hard-block verification screen (Section 5.5) |
| `lib/widgets/auth_gate.dart` | New | Auth-state-driven router (Section 7) |
| `lib/widgets/splash_screen.dart` | New | Brief loading state while `authStateChanges` resolves (1 frame in practice) |
| `lib/widgets/firebase_setup_screen.dart` | New | Static "Firebase not configured" screen with link to `SETUP_FIREBASE.md` |
| `lib/screens/main_shell.dart` | Modified | Add "Sign out" tile to the side drawer |
| `test/services/auth_service_test.dart` | New | Unit tests for AuthService |
| `test/models/user_profile_test.dart` | New | UserProfile serialization tests |
| `test/screens/auth_screen_test.dart` | New | Widget tests for AuthScreen |
| `test/screens/email_verification_screen_test.dart` | New | Widget tests for EmailVerificationScreen |
| `test/widgets/auth_gate_test.dart` | New | Widget tests for AuthGate routing |
| `test/widget_test.dart` | Modified | Update smoke test to pump `AuthGate` |
| `android/app/build.gradle` | Modified | Add `com.google.gms.google-services` plugin (FlutterFire scaffold adds it) |
| `android/app/src/main/AndroidManifest.xml` | Modified | Add `INTERNET` permission (FlutterFire scaffold; harmless if already present) |
| `android/settings.gradle` | Modified | Add `google-services` classpath (FlutterFire scaffold) |
| `ios/Runner/Info.plist` | Modified | Add `CFBundleURLTypes` for Google Sign-In (FlutterFire scaffold) |
| `ios/Podfile` | Modified | Pod updates (FlutterFire scaffold) |
| `README.md` | Modified | New "Firebase setup" section |
| `SETUP_FIREBASE.md` | New | Step-by-step walkthrough for the user |

No changes to: `lib/screens/onboarding_screen.dart`, `lib/screens/daily_log_screen.dart`, `lib/screens/dashboard_screen.dart`, `lib/screens/extra_input_screen.dart`, `lib/screens/progress_screen.dart`, `lib/theme/app_theme.dart`.

---

## 11. Dependencies

### Runtime

```yaml
dependencies:
  firebase_core: ^3.6.0
  firebase_auth: ^5.3.1
  cloud_firestore: ^5.4.4
  google_sign_in: ^6.2.1   # transitively used by firebase_auth; declared explicitly for clarity
```

`google_sign_in` is a transitive dependency of `firebase_auth` for the `GoogleAuthProvider()` path; declaring it explicitly makes the dependency visible and avoids surprises if a future Firebase refactor changes the transitive tree. v1 still imports the package only via `firebase_auth`'s `signInWithProvider`; no direct `google_sign_in` API calls.

### Dev / test

```yaml
dev_dependencies:
  firebase_auth_mocks: ^0.14.0
  fake_cloud_firestore: ^3.0.1
```

These are sufficient for unit-level testing without standing up the Firebase Emulator Suite. Emulator-based integration tests are deferred to sub-project B.

---

## 12. Platform Configuration

### Android (FlutterFire scaffold generates these; we commit them)

- `android/app/google-services.json` — generated by `flutterfire configure`. **Not committed** (added to `.gitignore` per FlutterFire convention; user downloads from Firebase Console).
- `android/app/build.gradle` — `apply plugin: 'com.google.gms.google-services'`
- `android/settings.gradle` — classpath for `com.google.gms:google-services:4.4.2`
- `android/app/src/main/AndroidManifest.xml` — `<uses-permission android:name="android.permission.INTERNET" />`

### iOS (FlutterFire scaffold generates these; we commit them)

- `ios/Runner/GoogleService-Info.plist` — generated by `flutterfire configure`. **Not committed** (same reason as Android).
- `ios/Runner/Info.plist` — `CFBundleURLTypes` entry for Google Sign-In URL scheme.
- `ios/Podfile` — `platform :ios, '13.0'` minimum (Firebase requirement); `pod install` after.

### Web (out of scope for v1)
Not configured. The app builds for web today, but the auth flow is mobile-first. A future sub-project can add `firebase_auth_web` and update the AuthScreen if web is in scope.

### Windows / macOS / Linux desktop
Not configured. Auth flows for desktop require additional platform setup that is out of scope for this sub-project.

---

## 13. Cutover Plan

The cutover is designed so the app stays bootable and the existing smoke test passes **even if `firebase_options.dart` is the placeholder**, because `FirebaseNotConfiguredException` is caught at the top level and routed to the setup screen.

Sequence:
1. Implement code, write tests, `flutter analyze` and `flutter test` pass
2. Commit with `firebase_options.dart` as a placeholder that throws on load (so the user can `git clone` and run without secrets)
3. User reads `SETUP_FIREBASE.md`:
   - Create a Firebase project at https://console.firebase.google.com
   - Enable Email/Password and Google providers in Authentication
   - Create a Cloud Firestore database (Native mode, default region)
   - Run `dart pub global activate flutterfire_cli`
   - Run `flutterfire configure` and select their project for the platforms they care about
   - Run `flutter pub get` and `flutter run`
4. User reports any provider/config issues; we iterate

If the user wants to test on multiple devices (Android phone, emulator, iOS sim), each platform needs its own configuration in the Firebase Console — `flutterfire configure` handles that.

---

## 14. Out-of-Scope Items and Future Work

These are explicitly **not** in this sub-project and are tracked for later:

- **Password reset** — needs a "Forgot password?" link on `AuthScreen`, calling `AuthService.sendPasswordResetEmail()`. Deferred.
- **Email change** — needs the user to re-authenticate first (`reauthenticateWithCredential`). Deferred.
- **Multi-factor authentication** — Firebase Auth supports TOTP and SMS MFA. Deferred.
- **Auth state persistence / token refresh** — Firebase Auth handles this automatically; no work needed in `AuthService`.
- **Firestore security rules** — currently the database is open. **A security rules file MUST be added before the app is shipped to production, but the file is in the deployment domain, not the app code, and is best handled as part of sub-project B when the first user-written data hits Firestore.** Tracked.
- **Local caching with `shared_preferences`** — useful for offline-friendly behavior. Not needed for A; revisit in C.
- **App Check** — protects backend resources from abuse. Optional; can be added in D if abuse is observed.
- **The "Login → Daily Log" landing-page change** — handled in sub-project B.
- **Sign-out confirmation dialog** — minor UX; will add if requested.

---

## 15. Open Questions

None. All questions raised during brainstorming have been resolved:

- ✅ Scope: Lean foundation (no FCM, no password reset)
- ✅ Firebase project: User will create; we scaffold
- ✅ Verification UX: Hard block with dedicated screen
- ✅ Auth architecture: AuthService layer + AppState delegates
- ✅ Onboarding flow: Drop step indicator; keep Onboarding + Auth
- ✅ Routing: Approach 1 — `AuthGate` widget, imperative `Navigator` stays for now; `go_router` migration in B
- ✅ Chat UI tech: TBD in D; not affected by A
- ✅ AI provider: TBD in D; not affected by A

---

## 16. Success Criteria

A reviewer should be able to confirm:

1. `flutter analyze` reports zero errors and no new warnings introduced.
2. `flutter test` passes all suites, including the new ones.
3. With a real Firebase project configured: a user can sign in with Google or email, see `EmailVerificationScreen` after sign-up, click the link in their email, click "I've verified, continue", and reach `MainShell`. **This path is verified manually by the user, since it requires a real Firebase project and a real email inbox; no automated test covers it.**
4. With `firebase_options.dart` as a placeholder: the app launches to a friendly "Firebase not configured" screen, and `flutter test` still passes (no real Firebase required). The AuthGate widget test simulates this by injecting `FirebaseNotConfiguredException` into scope.
5. The existing daily-log, dashboard, energy, and progress screens are unchanged in behavior; their widget tests (when added) would still pass without any Firebase dependency.
6. `AppState` reads no Firebase APIs directly; the daily-log data path remains independent of auth state.
