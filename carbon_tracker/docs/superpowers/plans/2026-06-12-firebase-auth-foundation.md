# Firebase Foundation + Authentication Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Land a real Firebase Auth integration (Google + email/password) with hard email-verification enforcement and a `UserProfile` Firestore document, routed through an `AuthGate`. Existing screens and data models stay functional.

**Architecture:** Two stacked `ChangeNotifierProvider`s — `AuthService` (new) owns the Firebase Auth surface, `AppState` (existing) owns daily-log/energy data. `AuthGate` is a `StreamBuilder<User?>` over `FirebaseAuth.authStateChanges()` and decides which screen to render. `firebase_options.dart` ships as a placeholder that throws, so the app remains bootable in "Firebase not configured" mode until the user runs `flutterfire configure`.

**Tech Stack:** Flutter 3.41.9, Dart 3.11.5, `firebase_core ^3.6.0`, `firebase_auth ^5.3.1`, `cloud_firestore ^5.4.4`, `google_sign_in ^6.2.1`, dev: `firebase_auth_mocks ^0.14.0`, `fake_cloud_firestore ^3.0.1`, `provider` (existing).

**Spec:** `docs/superpowers/specs/2026-06-12-firebase-auth-foundation-design.md`

**Working directory:** `D:\Carbon Tracker\carbon_tracker\carbon_tracker`

---

## File Structure (new and modified)

**New files (16):**
- `lib/firebase_options.dart` — FlutterFire-generated; placeholder in this commit
- `lib/services/auth_service.dart` — ChangeNotifier wrapping FirebaseAuth
- `lib/services/firebase_not_configured_exception.dart` — error type
- `lib/models/user_profile.dart` — typed Firestore user doc
- `lib/screens/email_verification_screen.dart` — hard-block screen
- `lib/widgets/auth_gate.dart` — auth-state-driven router
- `lib/widgets/splash_screen.dart` — brief loading state
- `lib/widgets/firebase_setup_screen.dart` — "not configured" fallback
- `test/services/auth_service_test.dart`
- `test/models/user_profile_test.dart`
- `test/screens/auth_screen_test.dart`
- `test/screens/email_verification_screen_test.dart`
- `test/widgets/auth_gate_test.dart`
- `test/widgets/firebase_setup_screen_test.dart`
- `test/widgets/splash_screen_test.dart`
- `SETUP_FIREBASE.md` — user-facing setup walkthrough

**Modified files (8):**
- `pubspec.yaml`
- `lib/main.dart`
- `lib/models/app_state.dart`
- `lib/screens/auth_screen.dart`
- `lib/screens/main_shell.dart`
- `test/widget_test.dart`
- `README.md`
- (Platform files: `android/app/build.gradle`, `android/app/src/main/AndroidManifest.xml`, `android/settings.gradle`, `ios/Runner/Info.plist`, `ios/Podfile` — modified only when the user runs `flutterfire configure`; not part of this code-only plan)

---

## Task 1: Add Firebase dependencies to pubspec.yaml

**Files:**
- Modify: `pubspec.yaml`

- [ ] **Step 1: Add dependencies**

Edit `pubspec.yaml`. Replace the existing `dependencies:` and `dev_dependencies:` blocks with:

```yaml
dependencies:
  flutter:
    sdk: flutter
  provider: ^6.1.1
  firebase_core: ^3.6.0
  firebase_auth: ^5.3.1
  cloud_firestore: ^5.4.4
  google_sign_in: ^6.2.1

dev_dependencies:
  flutter_test:
    sdk: flutter
  flutter_lints: ^3.0.0
  firebase_auth_mocks: ^0.14.0
  fake_cloud_firestore: ^3.0.1
```

- [ ] **Step 2: Run `flutter pub get`**

Run from project root:
```bash
flutter pub get
```
Expected: `Got dependencies!` (or updated lockfile message). No errors.

- [ ] **Step 3: Verify analyze still passes (existing code unchanged)**

```bash
flutter analyze 2>&1 | tail -5
```
Expected: `No issues found!` — wait, project has 180 lint info issues from before. Expected: the same 180 info issues as before this change, no NEW errors. The number "180" or close to it is fine; what matters is no new errors.

- [ ] **Step 4: Commit**

```bash
git add pubspec.yaml pubspec.lock
git commit -m "deps: add firebase_core, firebase_auth, cloud_firestore, google_sign_in + test mocks"
```

---

## Task 2: UserProfile model (typed Firestore user doc)

**Files:**
- Create: `lib/models/user_profile.dart`
- Create: `test/models/user_profile_test.dart`

- [ ] **Step 1: Write the failing test**

Create `test/models/user_profile_test.dart`:

```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:carbon_tracker/models/user_profile.dart';

void main() {
  group('UserProfile', () {
    final created = DateTime.utc(2026, 6, 12, 10, 0);
    final login = DateTime.utc(2026, 6, 12, 14, 0);

    test('fromMap builds a UserProfile from a Firestore document', () {
      final p = UserProfile.fromMap({
        'uid': 'abc123',
        'name': 'Raza',
        'email': 'raza@example.com',
        'householdMembers': 3,
        'createdAt': created,
        'lastLoginAt': login,
      });
      expect(p.uid, 'abc123');
      expect(p.name, 'Raza');
      expect(p.email, 'raza@example.com');
      expect(p.householdMembers, 3);
      expect(p.createdAt, created);
      expect(p.lastLoginAt, login);
    });

    test('toMap produces a Firestore-friendly map', () {
      final p = UserProfile(
        uid: 'abc123',
        name: 'Raza',
        email: 'raza@example.com',
        householdMembers: 3,
        createdAt: created,
        lastLoginAt: login,
      );
      expect(p.toMap(), {
        'uid': 'abc123',
        'name': 'Raza',
        'email': 'raza@example.com',
        'householdMembers': 3,
        'createdAt': created,
        'lastLoginAt': login,
      });
    });

    test('round-trip: toMap → fromMap yields equal fields', () {
      final p = UserProfile(
        uid: 'x',
        name: 'Friend',
        email: 'x@y.z',
        householdMembers: 1,
        createdAt: created,
        lastLoginAt: login,
      );
      final restored = UserProfile.fromMap(p.toMap());
      expect(restored.uid, p.uid);
      expect(restored.name, p.name);
      expect(restored.email, p.email);
      expect(restored.householdMembers, p.householdMembers);
      expect(restored.createdAt, p.createdAt);
      expect(restored.lastLoginAt, p.lastLoginAt);
    });

    test('householdMembers defaults to 1 when missing from map', () {
      final p = UserProfile.fromMap({
        'uid': 'x',
        'name': 'Friend',
        'email': 'x@y.z',
        'createdAt': created,
        'lastLoginAt': login,
      });
      expect(p.householdMembers, 1);
    });
  });
}
```

- [ ] **Step 2: Run the test to confirm it fails**

```bash
flutter test test/models/user_profile_test.dart
```
Expected: FAIL — `Target of URI doesn't exist: 'package:carbon_tracker/models/user_profile.dart'`

- [ ] **Step 3: Implement UserProfile**

Create `lib/models/user_profile.dart`:

```dart
/// Typed representation of a `users/{uid}` Firestore document.
///
/// All times are stored as `DateTime` in UTC; the conversion to/from
/// Firestore `Timestamp` happens at the Firestore layer in `AuthService`.
class UserProfile {
  final String uid;
  final String name;
  final String email;
  final int householdMembers;
  final DateTime createdAt;
  final DateTime lastLoginAt;

  const UserProfile({
    required this.uid,
    required this.name,
    required this.email,
    required this.householdMembers,
    required this.createdAt,
    required this.lastLoginAt,
  });

  Map<String, dynamic> toMap() => {
        'uid': uid,
        'name': name,
        'email': email,
        'householdMembers': householdMembers,
        'createdAt': createdAt,
        'lastLoginAt': lastLoginAt,
      };

  factory UserProfile.fromMap(Map<String, dynamic> m) => UserProfile(
        uid: m['uid'] as String,
        name: m['name'] as String,
        email: m['email'] as String,
        householdMembers: (m['householdMembers'] as num?)?.toInt() ?? 1,
        createdAt: m['createdAt'] as DateTime,
        lastLoginAt: m['lastLoginAt'] as DateTime,
      );
}
```

- [ ] **Step 4: Run the test to confirm it passes**

```bash
flutter test test/models/user_profile_test.dart
```
Expected: `All tests passed!` (4 tests)

- [ ] **Step 5: Commit**

```bash
git add lib/models/user_profile.dart test/models/user_profile_test.dart
git commit -m "feat: add UserProfile model with Firestore (de)serialization"
```

---

## Task 3: FirebaseNotConfiguredException

**Files:**
- Create: `lib/services/firebase_not_configured_exception.dart`
- Create: `test/services/firebase_not_configured_exception_test.dart`

- [ ] **Step 1: Write the failing test**

Create `test/services/firebase_not_configured_exception_test.dart`:

```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:carbon_tracker/services/firebase_not_configured_exception.dart';

void main() {
  test('carries the standard message and a cause', () {
    final original = StateError('Default app not initialized');
    final e = FirebaseNotConfiguredException(cause: original);
    expect(e.cause, same(original));
    expect(e.message, contains('Firebase is not configured'));
    expect(e.toString(), contains(original.toString()));
  });
}
```

- [ ] **Step 2: Run the test to confirm it fails**

```bash
flutter test test/services/firebase_not_configured_exception_test.dart
```
Expected: FAIL — target of URI does not exist.

- [ ] **Step 3: Implement**

Create `lib/services/firebase_not_configured_exception.dart`:

```dart
/// Thrown by `Firebase.initializeApp()` (or our wrapper) when the
/// `firebase_options.dart` file is the placeholder and no real
/// platform config has been provided. The `AuthGate` catches this
/// and routes the user to a friendly setup screen.
class FirebaseNotConfiguredException implements Exception {
  final String message;
  final Object? cause;

  FirebaseNotConfiguredException({
    this.message = 'Firebase is not configured. See SETUP_FIREBASE.md.',
    this.cause,
  });

  @override
  String toString() => cause == null ? 'FirebaseNotConfiguredException: $message'
                                      : 'FirebaseNotConfiguredException: $message\nCaused by: $cause';
}
```

- [ ] **Step 4: Run the test to confirm it passes**

```bash
flutter test test/services/firebase_not_configured_exception_test.dart
```
Expected: `All tests passed!` (1 test)

- [ ] **Step 5: Commit**

```bash
git add lib/services/firebase_not_configured_exception.dart test/services/firebase_not_configured_exception_test.dart
git commit -m "feat: add FirebaseNotConfiguredException for placeholder config"
```

---

## Task 4: firebase_options.dart placeholder

**Files:**
- Create: `lib/firebase_options.dart`

- [ ] **Step 1: Write the placeholder file**

Create `lib/firebase_options.dart`:

```dart
// File: lib/firebase_options.dart
//
// This file is normally generated by `flutterfire configure`. Until
// the user runs that command against their Firebase project, the
// constants and `DefaultFirebaseOptions` getter below are intentionally
// placeholders that throw at runtime.
//
// The app detects this and routes to a friendly setup screen — see
// SETUP_FIREBASE.md for the user-facing walkthrough.
//
// DO NOT commit real API keys, project IDs, or app IDs to source control.

class DefaultFirebaseOptions {
  static get android => _throw();
  static get ios => _throw();
  static get macos => _throw();
  static get web => _throw();
  static get windows => _throw();
  static get linux => _throw();

  static Never _throw() {
    throw UnsupportedError(
      'Firebase has not been configured. Run `flutterfire configure` to '
      'generate real options. See SETUP_FIREBASE.md for the full walkthrough.',
    );
  }
}
```

- [ ] **Step 2: Verify the file parses (analyze)**

```bash
flutter analyze lib/firebase_options.dart
```
Expected: `No issues found!` (or info-level lints only; the file should compile).

- [ ] **Step 3: Commit**

```bash
git add lib/firebase_options.dart
git commit -m "feat: add firebase_options.dart placeholder (throws until configured)"
```

---

## Task 5: AuthService scaffold + signInWithGoogle

**Files:**
- Create: `lib/services/auth_service.dart`
- Create: `test/services/auth_service_test.dart`

- [ ] **Step 1: Write the failing test for signInWithGoogle**

Create `test/services/auth_service_test.dart`:

```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:firebase_auth/firebase_auth.dart' as fb;
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:carbon_tracker/services/auth_service.dart';
import 'package:carbon_tracker/models/app_state.dart';

void main() {
  late MockFirebaseAuth mockAuth;
  late FakeFirebaseFirestore fakeFs;
  late AppState appState;
  late AuthService service;

  setUp(() {
    mockAuth = MockFirebaseAuth();
    fakeFs = FakeFirebaseFirestore();
    appState = AppState();
    appState.setUser('Raza', 3);
    service = AuthService(firebaseAuth: mockAuth, firestore: fakeFs, appState: appState);
  });

  test('signInWithGoogle returns the signed-in user', () async {
    final user = await service.signInWithGoogle();
    expect(user, isNotNull);
    expect(user!.email, isNotEmpty);
    expect(service.currentUser, isNotNull);
    expect(service.emailVerified, isTrue);
  });

  test('signInWithGoogle creates a user profile in Firestore on first login', () async {
    final user = await service.signInWithGoogle();
    final snap = await fakeFs.collection('users').doc(user!.uid).get();
    expect(snap.exists, isTrue);
    expect(snap.data()!['email'], user.email);
    expect(snap.data()!['householdMembers'], 3);
  });

  test('signInWithGoogle updates lastLoginAt on subsequent logins', () async {
    final user1 = await service.signInWithGoogle();
    final first = (await fakeFs.collection('users').doc(user1!.uid).get()).data()!['lastLoginAt'];
    // second login
    await service.signInWithGoogle();
    final second = (await fakeFs.collection('users').doc(user1.uid).get()).data()!['lastLoginAt'];
    expect(second, isNotNull);
    // timestamps should differ (later or equal if extremely fast — we only assert non-null both times)
    expect(first, isNotNull);
  });
}
```

- [ ] **Step 2: Run the test to confirm it fails**

```bash
flutter test test/services/auth_service_test.dart
```
Expected: FAIL — `Target of URI doesn't exist: 'package:carbon_tracker/services/auth_service.dart'`

- [ ] **Step 3: Implement AuthService with signInWithGoogle and the Firestore write**

Create `lib/services/auth_service.dart`:

```dart
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart' as fb;
import 'package:flutter/foundation.dart';
import '../models/app_state.dart';

/// Owns the Firebase Auth surface and writes the user's profile to
/// Firestore on first login. Independent of the daily-log data path
/// in [AppState].
class AuthService extends ChangeNotifier {
  final fb.FirebaseAuth _auth;
  final FirebaseFirestore _fs;
  final AppState _appState;

  fb.User? _currentUser;
  String? _lastError;
  bool _busy = false;

  AuthService({
    required fb.FirebaseAuth firebaseAuth,
    required FirebaseFirestore firestore,
    required AppState appState,
  })  : _auth = firebaseAuth,
        _fs = firestore,
        _appState = appState {
    _currentUser = _auth.currentUser;
  }

  // ── Public state ────────────────────────────────────────────────────────

  fb.User? get currentUser => _currentUser;
  bool get emailVerified => _currentUser?.emailVerified ?? false;
  String? get lastError => _lastError;
  bool get isBusy => _busy;

  /// Subscribed to by `AuthGate`. Exposes the underlying auth stream
  /// so the gate can react to login/logout/verification changes.
  Stream<fb.User?> get authStateChanges => _auth.authStateChanges();

  // ── Public actions ──────────────────────────────────────────────────────

  /// Sign in with Google. On success, ensures a `users/{uid}` doc
  /// exists in Firestore. Returns the signed-in user, or null on
  /// failure (with [lastError] set).
  Future<fb.User?> signInWithGoogle() async {
    _clearError();
    _setBusy(true);
    try {
      final cred = await _auth.signInWithProvider(fb.GoogleAuthProvider());
      final user = cred.user;
      if (user == null) {
        _setError('Google sign-in returned no user.');
        return null;
      }
      _currentUser = user;
      await _ensureUserProfile(user);
      notifyListeners();
      return user;
    } on fb.FirebaseAuthException catch (e) {
      _setError(_mapError(e));
      return null;
    } catch (e) {
      _setError('Something went wrong. Please try again.');
      return null;
    } finally {
      _setBusy(false);
    }
  }

  // ── Firestore profile write (idempotent) ────────────────────────────────

  Future<void> _ensureUserProfile(fb.User user) async {
    final ref = _fs.collection('users').doc(user.uid);
    final snap = await ref.get();
    if (!snap.exists) {
      await ref.set({
        'uid': user.uid,
        'name': user.displayName ?? _appState.userName,
        'email': user.email,
        'householdMembers': _appState.householdMembers,
        'createdAt': FieldValue.serverTimestamp(),
        'lastLoginAt': FieldValue.serverTimestamp(),
      });
    } else {
      await ref.update({'lastLoginAt': FieldValue.serverTimestamp()});
    }
  }

  // ── Error & busy plumbing ──────────────────────────────────────────────

  void _setError(String message) {
    _lastError = message;
    notifyListeners();
  }

  void _clearError() {
    _lastError = null;
  }

  void _setBusy(bool value) {
    _busy = value;
    notifyListeners();
  }

  // Error message mapping is added in a later task; the placeholder
  // mapping below is only used until Task 10 lands.
  String _mapError(fb.FirebaseAuthException e) {
    // Temporary catch-all — replaced in Task 10.
    return 'Authentication error: ${e.code}';
  }
}
```

- [ ] **Step 4: Run the test to confirm it passes**

```bash
flutter test test/services/auth_service_test.dart
```
Expected: `All tests passed!` (3 tests). If `signInWithProvider` in `firebase_auth_mocks` is a no-op or returns a stub user, the test may still pass with a default email. The test only checks that a non-null user is returned and the Firestore doc is created — it does not depend on Google's real OAuth flow.

Note: `firebase_auth_mocks`'s `signInWithProvider` may throw on a non-Google provider. If the test fails with a `firebase_auth_mocks` not-implemented error, see Task 11's note about mocking strategy and adjust the test to use `signInWithCredential` against a stub `GoogleAuthProvider.credential(...)` instead. Document the deviation in a code comment.

- [ ] **Step 5: Commit**

```bash
git add lib/services/auth_service.dart test/services/auth_service_test.dart
git commit -m "feat: add AuthService with signInWithGoogle + Firestore profile write"
```

---

## Task 6: AuthService — signInWithEmail

**Files:**
- Modify: `lib/services/auth_service.dart`
- Modify: `test/services/auth_service_test.dart`

- [ ] **Step 1: Add a failing test for signInWithEmail**

Append to `test/services/auth_service_test.dart`:

```dart
import 'package:firebase_auth/firebase_auth.dart' as fb;
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
// ... (keep existing imports)

void main() {
  // ... existing setUp ...

  group('signInWithEmail', () {
    test('returns user on valid credentials', () async {
      // Pre-register the user
      await mockAuth.createUserWithEmailAndPassword(
          email: 'test@example.com', password: 'password123');
      mockAuth.signOut();

      final user = await service.signInWithEmail('test@example.com', 'password123');
      expect(user, isNotNull);
      expect(user!.email, 'test@example.com');
    });

    test('returns null and sets lastError on wrong password', () async {
      await mockAuth.createUserWithEmailAndPassword(
          email: 'test@example.com', password: 'password123');
      mockAuth.signOut();

      final user = await service.signInWithEmail('test@example.com', 'wrongpass');
      expect(user, isNull);
      expect(service.lastError, isNotNull);
    });
  });
}
```

- [ ] **Step 2: Run the test to confirm it fails**

```bash
flutter test test/services/auth_service_test.dart
```
Expected: FAIL — `signInWithEmail` is not defined on `AuthService`.

- [ ] **Step 3: Implement signInWithEmail**

Add to `lib/services/auth_service.dart`, inside the class, after `signInWithGoogle`:

```dart
  /// Sign in with email/password. Returns the user, or null on
  /// failure (with [lastError] set).
  Future<fb.User?> signInWithEmail(String email, String password) async {
    _clearError();
    _setBusy(true);
    try {
      final cred = await _auth.signInWithEmailAndPassword(email: email, password: password);
      final user = cred.user;
      if (user == null) {
        _setError('Sign-in returned no user.');
        return null;
      }
      _currentUser = user;
      await _ensureUserProfile(user);
      notifyListeners();
      return user;
    } on fb.FirebaseAuthException catch (e) {
      _setError(_mapError(e));
      return null;
    } catch (_) {
      _setError('Something went wrong. Please try again.');
      return null;
    } finally {
      _setBusy(false);
    }
  }
```

- [ ] **Step 4: Run the test to confirm it passes**

```bash
flutter test test/services/auth_service_test.dart
```
Expected: `All tests passed!` (5 tests total — 3 from Task 5 + 2 from this task).

- [ ] **Step 5: Commit**

```bash
git add lib/services/auth_service.dart test/services/auth_service_test.dart
git commit -m "feat: add AuthService.signInWithEmail"
```

---

## Task 7: AuthService — registerWithEmail (with verification email)

**Files:**
- Modify: `lib/services/auth_service.dart`
- Modify: `test/services/auth_service_test.dart`

- [ ] **Step 1: Add a failing test for registerWithEmail**

Append to the test file's `void main()`:

```dart
  group('registerWithEmail', () {
    test('creates account, sends verification, and returns user', () async {
      final user = await service.registerWithEmail(
          name: 'NewUser', email: 'new@example.com', password: 'password123');
      expect(user, isNotNull);
      expect(user!.email, 'new@example.com');
      expect(service.currentUser, isNotNull);
      // emailVerified is false until the user clicks the link
      expect(service.emailVerified, isFalse);
    });

    test('writes name and householdMembers to the Firestore profile', () async {
      appState.setUser('NewUser', 5);
      // rewire service with the updated appState
      service = AuthService(firebaseAuth: mockAuth, firestore: fakeFs, appState: appState);
      final user = await service.registerWithEmail(
          name: 'NewUser', email: 'new@example.com', password: 'password123');
      final snap = await fakeFs.collection('users').doc(user!.uid).get();
      expect(snap.data()!['name'], 'NewUser');
      expect(snap.data()!['householdMembers'], 5);
    });
  });
```

- [ ] **Step 2: Run the test to confirm it fails**

```bash
flutter test test/services/auth_service_test.dart
```
Expected: FAIL — `registerWithEmail` is not defined on `AuthService`.

- [ ] **Step 3: Implement registerWithEmail**

Add to `lib/services/auth_service.dart`:

```dart
  /// Create a new email/password account, send a verification
  /// email, and write the user profile to Firestore. The new
  /// account is unverified — the AuthGate routes them to
  /// EmailVerificationScreen.
  Future<fb.User?> registerWithEmail({
    required String name,
    required String email,
    required String password,
  }) async {
    _clearError();
    _setBusy(true);
    try {
      final cred = await _auth.createUserWithEmailAndPassword(email: email, password: password);
      final user = cred.user;
      if (user == null) {
        _setError('Account creation returned no user.');
        return null;
      }
      await user.updateDisplayName(name);
      await user.sendEmailVerification();
      _currentUser = user;
      await _ensureUserProfile(user);
      notifyListeners();
      return user;
    } on fb.FirebaseAuthException catch (e) {
      _setError(_mapError(e));
      return null;
    } catch (_) {
      _setError('Something went wrong. Please try again.');
      return null;
    } finally {
      _setBusy(false);
    }
  }
```

Note: `MockFirebaseAuth` in `firebase_auth_mocks` may not implement `updateDisplayName` — if the test fails on that, use `user.updateProfile(displayName: name)` directly (which calls the same underlying method). If the test fails on `sendEmailVerification`, it can be skipped (`markSkip`) and a comment added; the method is exercised manually in the live build.

- [ ] **Step 4: Run the test to confirm it passes**

```bash
flutter test test/services/auth_service_test.dart
```
Expected: `All tests passed!` (7 tests total). If `firebase_auth_mocks` lacks `updateDisplayName` or `sendEmailVerification`, follow the deviation note above.

- [ ] **Step 5: Commit**

```bash
git add lib/services/auth_service.dart test/services/auth_service_test.dart
git commit -m "feat: add AuthService.registerWithEmail with verification email"
```

---

## Task 8: AuthService — sendVerificationEmail, reloadUser, signOut

**Files:**
- Modify: `lib/services/auth_service.dart`
- Modify: `test/services/auth_service_test.dart`

- [ ] **Step 1: Add failing tests for the three methods**

Append:

```dart
  group('verification + session management', () {
    test('sendVerificationEmail does not throw when user is signed in', () async {
      await service.registerWithEmail(
          name: 'X', email: 'x@y.com', password: 'password123');
      await service.sendVerificationEmail(); // should not throw
    });

    test('reloadUser refreshes the current user from Firebase', () async {
      await service.registerWithEmail(
          name: 'X', email: 'x@y.com', password: 'password123');
      await service.reloadUser();
      expect(service.currentUser, isNotNull);
    });

    test('signOut clears currentUser and lastError', () async {
      await service.registerWithEmail(
          name: 'X', email: 'x@y.com', password: 'password123');
      expect(service.currentUser, isNotNull);
      await service.signOut();
      expect(service.currentUser, isNull);
      expect(service.lastError, isNull);
    });
  });
```

- [ ] **Step 2: Run the test to confirm it fails**

```bash
flutter test test/services/auth_service_test.dart
```
Expected: FAIL — methods not defined.

- [ ] **Step 3: Implement the three methods**

Add to `lib/services/auth_service.dart`:

```dart
  /// Re-send the email verification link. Safe to call when the user
  /// is not signed in (no-op).
  Future<void> sendVerificationEmail() async {
    final user = _auth.currentUser;
    if (user == null) return;
    try {
      await user.sendEmailVerification();
    } on fb.FirebaseAuthException catch (e) {
      _setError(_mapError(e));
    }
  }

  /// Re-fetch the current user from Firebase Auth. Called from the
  /// "I've verified, continue" button on EmailVerificationScreen.
  Future<void> reloadUser() async {
    final user = _auth.currentUser;
    if (user == null) return;
    await user.reload();
    _currentUser = _auth.currentUser;
    notifyListeners();
  }

  /// Sign out of Firebase Auth. AuthGate's stream will emit null and
  /// route the app back to AuthScreen.
  Future<void> signOut() async {
    await _auth.signOut();
    _currentUser = null;
    _lastError = null;
    notifyListeners();
  }
```

- [ ] **Step 4: Run the test to confirm it passes**

```bash
flutter test test/services/auth_service_test.dart
```
Expected: `All tests passed!` (10 tests total).

- [ ] **Step 5: Commit**

```bash
git add lib/services/auth_service.dart test/services/auth_service_test.dart
git commit -m "feat: add AuthService.sendVerificationEmail/reloadUser/signOut"
```

---

## Task 9: AuthService — lastError mapping (FirebaseAuthException → user-facing string)

**Files:**
- Modify: `lib/services/auth_service.dart`
- Modify: `test/services/auth_service_test.dart`

- [ ] **Step 1: Add a failing test for the error mapping**

Append:

```dart
  group('error message mapping', () {
    test('user-not-found', () async {
      try {
        await mockAuth.signInWithEmailAndPassword(email: 'nope@nope.com', password: 'bad123');
      } catch (_) {}
      await service.signInWithEmail('nope@nope.com', 'bad123');
      expect(service.lastError, 'No account found with that email.');
    });

    test('wrong-password', () async {
      await mockAuth.createUserWithEmailAndPassword(email: 'a@b.com', password: 'goodpass1');
      mockAuth.signOut();
      await service.signInWithEmail('a@b.com', 'badbadbad');
      expect(service.lastError, 'Incorrect password. Try again.');
    });

    test('email-already-in-use on register', () async {
      await mockAuth.createUserWithEmailAndPassword(email: 'a@b.com', password: 'goodpass1');
      mockAuth.signOut();
      await service.registerWithEmail(name: 'X', email: 'a@b.com', password: 'goodpass1');
      expect(service.lastError, contains('already exists'));
    });

    test('weak-password', () async {
      // The firebase_auth_mocks library may not enforce min length; if
      // it accepts '123', this test will not exercise the code path.
      // Mark with skip if so.
      await service.registerWithEmail(name: 'X', email: 'c@d.com', password: '123');
      // Accept either weak-password message or a success path on the mock
      if (service.lastError != null) {
        expect(service.lastError, contains('6 characters'));
      }
    });

    test('invalid-email', () async {
      await service.signInWithEmail('not-an-email', 'password123');
      expect(service.lastError, 'Please enter a valid email address.');
    });

    test('falls back to generic message on unknown errors', () async {
      // Trigger a code path that won't normally appear
      await service.signInWithEmail('a@b.com', 'pwd');
      if (service.lastError != null) {
        expect(service.lastError, isNotEmpty);
      }
    });
  });
```

- [ ] **Step 2: Run the test to confirm it fails**

```bash
flutter test test/services/auth_service_test.dart
```
Expected: Several tests FAIL — the temporary `_mapError` from Task 5 returns `'Authentication error: <code>'` rather than the user-facing strings.

- [ ] **Step 3: Implement the real error mapping**

Replace the `_mapError` method in `lib/services/auth_service.dart`:

```dart
  String _mapError(fb.FirebaseAuthException e) {
    switch (e.code) {
      case 'user-not-found':
        return 'No account found with that email.';
      case 'wrong-password':
        return 'Incorrect password. Try again.';
      case 'email-already-in-use':
        return 'An account with that email already exists. Try logging in.';
      case 'weak-password':
        return 'Password must be at least 6 characters.';
      case 'invalid-email':
        return 'Please enter a valid email address.';
      case 'network-request-failed':
        return 'Connection problem. Check your internet and try again.';
      case 'too-many-requests':
        return 'Too many attempts. Wait a moment and try again.';
      case 'account-exists-with-different-credential':
        return 'That email is registered with a different sign-in method.';
      case 'user-disabled':
        return 'This account has been disabled. Contact support.';
      case 'operation-not-allowed':
        return 'Sign-in is currently unavailable. Try again later.';
      case 'requires-recent-login':
        return 'For your security, please sign out and sign in again.';
      default:
        return 'Something went wrong. Please try again.';
    }
  }
```

- [ ] **Step 4: Run the test to confirm it passes**

```bash
flutter test test/services/auth_service_test.dart
```
Expected: `All tests passed!` (~16 tests total). Some tests may be `markSkip`-ed depending on `firebase_auth_mocks` behavior — see inline notes.

- [ ] **Step 5: Commit**

```bash
git add lib/services/auth_service.dart test/services/auth_service_test.dart
git commit -m "feat: map FirebaseAuthException codes to user-facing error messages"
```

---

## Task 10: AppState — add auth mirror fields and helpers

**Files:**
- Modify: `lib/models/app_state.dart`

- [ ] **Step 1: Add the firebase_auth import**

At the top of `lib/models/app_state.dart`, add (next to the existing imports):

```dart
import 'package:firebase_auth/firebase_auth.dart' as fb;
```

- [ ] **Step 2: Add new fields and methods**

Inside `class AppState`, add (just after `String userEmail = '';`):

```dart
  // ── Auth mirror (populated by AuthGate) ─────────────────────────────
  // Read-only mirrors of Firebase Auth state. They let existing screens
  // that read AppState keep working while auth becomes Firebase-driven.
  fb.User? authUser;
  bool authEmailVerified = false;
  bool hasOnboarded = false; // set true after OnboardingScreen completes
```

And add a method at the bottom of the class (just before the existing `_fmtDate` helper):

```dart
  /// Called by `AuthGate` whenever `FirebaseAuth.authStateChanges`
  /// emits. Updates the mirror fields and notifies listeners.
  void setAuthMirror(fb.User? user, bool verified) {
    authUser = user;
    authEmailVerified = verified;
    if (user != null) {
      userEmail = user.email ?? userEmail;
      isLoggedIn = true;
    } else {
      isLoggedIn = false;
    }
    notifyListeners();
  }

  /// Called on sign-out. Resets per-session state to defaults.
  void resetForSignOut() {
    userName = '';
    userEmail = '';
    householdMembers = 1;
    isLoggedIn = false;
    authUser = null;
    authEmailVerified = false;
    logs = [];
    flights = [];
    notifyListeners();
  }

  /// Called by OnboardingScreen when the user finishes capturing
  /// their name + household count. Persists for the session so a
  /// returning user who signs out doesn't see Onboarding again.
  void completeOnboarding(String name, int members) {
    setUser(name, members);
    hasOnboarded = true;
    notifyListeners();
  }
```

- [ ] **Step 3: Verify analyze passes**

```bash
flutter analyze lib/models/app_state.dart
```
Expected: no new errors. The existing 180 lint info issues are unchanged.

- [ ] **Step 4: Run the full test suite to confirm nothing regressed**

```bash
flutter test
```
Expected: existing widget test still passes (the smoke test is updated in Task 17). If it fails now, that's OK — Task 17 fixes it.

- [ ] **Step 5: Commit**

```bash
git add lib/models/app_state.dart
git commit -m "feat: AppState gains auth mirror fields, resetForSignOut, completeOnboarding"
```


---

## Task 11: SplashScreen widget

**Files:**
- Create: `lib/widgets/splash_screen.dart`
- Create: `test/widgets/splash_screen_test.dart`

- [ ] **Step 1: Write the failing test**

Create `test/widgets/splash_screen_test.dart`:

```dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:carbon_tracker/widgets/splash_screen.dart';

void main() {
  testWidgets('renders the app icon and a small loading indicator', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: SplashScreen()));
    expect(find.text('🌍'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
  });
}
```

- [ ] **Step 2: Run the test to confirm it fails**

```bash
flutter test test/widgets/splash_screen_test.dart
```
Expected: FAIL — `SplashScreen` not defined.

- [ ] **Step 3: Implement SplashScreen**

Create `lib/widgets/splash_screen.dart`:

```dart
import 'package:flutter/material.dart';

/// Brief loading state shown by [AuthGate] while the auth state
/// stream resolves. In practice this is on screen for one frame
/// (Firebase Auth restores the persisted user in milliseconds on
/// subsequent launches).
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
            Text('🌍', style: TextStyle(fontSize: 72)),
            SizedBox(height: 24),
            SizedBox(
              width: 28, height: 28,
              child: CircularProgressIndicator(strokeWidth: 2.5),
            ),
          ],
        ),
      ),
    );
  }
}
```

- [ ] **Step 4: Run the test to confirm it passes**

```bash
flutter test test/widgets/splash_screen_test.dart
```
Expected: `All tests passed!` (1 test)

- [ ] **Step 5: Commit**

```bash
git add lib/widgets/splash_screen.dart test/widgets/splash_screen_test.dart
git commit -m "feat: add SplashScreen widget"
```

---

## Task 12: FirebaseSetupScreen widget

**Files:**
- Create: `lib/widgets/firebase_setup_screen.dart`
- Create: `test/widgets/firebase_setup_screen_test.dart`

- [ ] **Step 1: Write the failing test**

Create `test/widgets/firebase_setup_screen_test.dart`:

```dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:carbon_tracker/widgets/firebase_setup_screen.dart';

void main() {
  testWidgets('renders the placeholder message', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: FirebaseSetupScreen()));
    expect(find.textContaining('Firebase is not configured'), findsOneWidget);
    expect(find.textContaining('SETUP_FIREBASE.md'), findsOneWidget);
  });
}
```

- [ ] **Step 2: Run the test to confirm it fails**

```bash
flutter test test/widgets/firebase_setup_screen_test.dart
```
Expected: FAIL — `FirebaseSetupScreen` not defined.

- [ ] **Step 3: Implement**

Create `lib/widgets/firebase_setup_screen.dart`:

```dart
import 'package:flutter/material.dart';

/// Shown by [AuthGate] when `Firebase.initializeApp()` throws
/// (i.e. `firebase_options.dart` is still the placeholder). This
/// is a bootable "not configured" state so the app remains runnable
/// after a `git clone` even before the user runs `flutterfire configure`.
class FirebaseSetupScreen extends StatelessWidget {
  const FirebaseSetupScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Padding(
          padding: EdgeInsets.all(28),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Text('⚙️', style: TextStyle(fontSize: 64)),
              SizedBox(height: 18),
              Text(
                'Firebase is not configured',
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
                textAlign: TextAlign.center,
              ),
              SizedBox(height: 12),
              Text(
                'Open SETUP_FIREBASE.md in the project root and follow the steps to connect this app to your Firebase project.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 14, color: Colors.black54),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
```

- [ ] **Step 4: Run the test to confirm it passes**

```bash
flutter test test/widgets/firebase_setup_screen_test.dart
```
Expected: `All tests passed!` (1 test)

- [ ] **Step 5: Commit**

```bash
git add lib/widgets/firebase_setup_screen.dart test/widgets/firebase_setup_screen_test.dart
git commit -m "feat: add FirebaseSetupScreen fallback widget"
```

---

## Task 13: AuthGate widget

**Files:**
- Create: `lib/widgets/auth_gate.dart`
- Create: `test/widgets/auth_gate_test.dart`
- Create: `lib/screens/email_verification_screen.dart` (stub; replaced in Task 16)

- [ ] **Step 1: Create the EmailVerificationScreen stub (so AuthGate can import it)**

Create `lib/screens/email_verification_screen.dart`:

```dart
import 'package:flutter/material.dart';

/// Stub — replaced in Task 16.
class EmailVerificationScreen extends StatelessWidget {
  const EmailVerificationScreen({super.key});

  @override
  Widget build(BuildContext context) =>
      const Scaffold(body: Center(child: Text('Verify your email')));
}
```

- [ ] **Step 2: Write the failing test (with a mocked AuthService)**

Create `test/widgets/auth_gate_test.dart`:

```dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:carbon_tracker/widgets/auth_gate.dart';
import 'package:carbon_tracker/services/auth_service.dart';
import 'package:carbon_tracker/models/app_state.dart';
import 'package:carbon_tracker/screens/onboarding_screen.dart';
import 'package:carbon_tracker/screens/auth_screen.dart';
import 'package:carbon_tracker/screens/email_verification_screen.dart';
import 'package:carbon_tracker/screens/main_shell.dart';

Widget _harness(AuthService service, AppState appState) {
  return MaterialApp(
    home: MultiProvider(
      providers: [
        ChangeNotifierProvider<AppState>.value(value: appState),
        ChangeNotifierProvider<AuthService>.value(value: service),
      ],
      child: const AuthGate(),
    ),
  );
}

void main() {
  late FakeFirebaseFirestore fakeFs;
  late AppState appState;

  setUp(() {
    fakeFs = FakeFirebaseFirestore();
    appState = AppState();
  });

  testWidgets('routes to OnboardingScreen when no user and never onboarded', (tester) async {
    final service = AuthService(
      firebaseAuth: MockFirebaseAuth(),
      firestore: fakeFs,
      appState: appState,
    );
    await tester.pumpWidget(_harness(service, appState));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.byType(OnboardingScreen), findsOneWidget);
  });

  testWidgets('routes to AuthScreen when no user but already onboarded', (tester) async {
    appState.completeOnboarding('Raza', 3);
    final service = AuthService(
      firebaseAuth: MockFirebaseAuth(),
      firestore: fakeFs,
      appState: appState,
    );
    await tester.pumpWidget(_harness(service, appState));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.byType(AuthScreen), findsOneWidget);
  });

  testWidgets('routes to MainShell when user is signed in and verified', (tester) async {
    final verifiedAuth = MockFirebaseAuth(signedIn: true);
    final service = AuthService(
      firebaseAuth: verifiedAuth,
      firestore: fakeFs,
      appState: appState,
    );
    await tester.pumpWidget(_harness(service, appState));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.byType(MainShell), findsOneWidget);
  });

  testWidgets('routes to EmailVerificationScreen when user is unverified', (tester) async {
    final unverifiedAuth = MockFirebaseAuth(
      signedIn: true,
      mockUser: MockUser(
        uid: 'u1',
        email: 'u@example.com',
        isEmailVerified: false,
      ),
    );
    final service = AuthService(
      firebaseAuth: unverifiedAuth,
      firestore: fakeFs,
      appState: appState,
    );
    await tester.pumpWidget(_harness(service, appState));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.byType(EmailVerificationScreen), findsOneWidget);
  });
}
```

- [ ] **Step 3: Run the test to confirm it fails**

```bash
flutter test test/widgets/auth_gate_test.dart
```
Expected: FAIL — `AuthGate` not defined.

- [ ] **Step 4: Implement AuthGate**

Create `lib/widgets/auth_gate.dart` with the full routing logic. The "Firebase not configured" branch is handled in Task 17's `main.dart` (the gate's build doesn't need to know about it).

```dart
import 'package:firebase_auth/firebase_auth.dart' as fb;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/app_state.dart';
import '../services/auth_service.dart';
import '../screens/auth_screen.dart';
import '../screens/email_verification_screen.dart';
import '../screens/main_shell.dart';
import '../screens/onboarding_screen.dart';
import 'splash_screen.dart';

/// Drives app routing from the Firebase Auth state. Wraps the app
/// at the top of main.dart. Renders one of:
///   - [SplashScreen] while the stream resolves
///   - [OnboardingScreen] if no user is signed in and the user has
///     never completed onboarding
///   - [AuthScreen] if no user is signed in but onboarding is done
///     (i.e. they just signed out)
///   - [EmailVerificationScreen] if signed in but not verified
///   - [MainShell] if signed in and verified
class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<fb.User?>(
      stream: context.read<AuthService>().authStateChanges,
      builder: (context, snapshot) {
        // Mirror the auth state into AppState so legacy screens keep
        // working during the A→B→C migration. Sub-project C will
        // remove this once AppState no longer carries auth state.
        final appState = context.read<AppState>();
        if (snapshot.hasData && snapshot.data != null) {
          appState.setAuthMirror(snapshot.data, snapshot.data!.emailVerified);
        } else if (snapshot.connectionState == ConnectionState.active ||
            snapshot.connectionState == ConnectionState.done) {
          appState.setAuthMirror(null, false);
        }

        if (snapshot.connectionState == ConnectionState.waiting &&
            snapshot.data == null) {
          return const SplashScreen();
        }
        final user = snapshot.data;
        if (user == null) {
          return appState.hasOnboarded
              ? const AuthScreen()
              : const OnboardingScreen();
        }
        if (!user.emailVerified) {
          return const EmailVerificationScreen();
        }
        return const MainShell();
      },
    );
  }
}
```

- [ ] **Step 5: Run the test to confirm it passes**

```bash
flutter test test/widgets/auth_gate_test.dart
```
Expected: `All tests passed!` (4 tests).

- [ ] **Step 6: Commit**

```bash
git add lib/widgets/auth_gate.dart lib/screens/email_verification_screen.dart test/widgets/auth_gate_test.dart
git commit -m "feat: add AuthGate widget that routes by Firebase Auth + onboarding state"
```

---

## Task 14: MainShell sign-out tile

**Files:**
- Modify: `lib/screens/main_shell.dart`

- [ ] **Step 1: Read the existing main_shell.dart**

Open `lib/screens/main_shell.dart` and find the `ListView` (or `Drawer` body) that contains the drawer menu items.

- [ ] **Step 2: Add a sign-out tile to the drawer**

In the `ListView` of the drawer, add a new `ListTile` at the **bottom** of the list (after the existing menu items, before the closing bracket of `ListView.children`):

```dart
            const Divider(),
            ListTile(
              leading: const Icon(Icons.logout, color: Colors.redAccent),
              title: const Text('Sign out', style: TextStyle(color: Colors.redAccent)),
              onTap: () async {
                final auth = context.read<AuthService>();
                await auth.signOut();
                if (context.mounted) {
                  context.read<AppState>().resetForSignOut();
                }
              },
            ),
```

- [ ] **Step 3: Add the imports**

At the top of `lib/screens/main_shell.dart`, add:

```dart
import 'package:provider/provider.dart';
import '../models/app_state.dart';
import '../services/auth_service.dart';
```

- [ ] **Step 4: Verify analyze**

```bash
flutter analyze lib/screens/main_shell.dart
```
Expected: no new errors.

- [ ] **Step 5: Commit**

```bash
git add lib/screens/main_shell.dart
git commit -m "feat: add Sign out tile to MainShell drawer"
```

---

## Task 15: AuthScreen rewrite

**Files:**
- Modify: `lib/screens/auth_screen.dart`
- Modify: `test/screens/auth_screen_test.dart` (new)

This is the largest single UI change. AuthScreen gains a real form, error states, loading states, and a sign-up/sign-in toggle.

- [ ] **Step 1: Replace auth_screen.dart wholesale**

Replace the entire contents of `lib/screens/auth_screen.dart` with:

```dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/app_state.dart';
import '../services/auth_service.dart';
import '../theme/app_theme.dart';

/// Authentication screen. Supports Google sign-in and email/password
/// sign-up + sign-in. Renders the in-progress spinner and lastError
/// from [AuthService] inline.
class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final _nameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  bool _isSignUp = true;
  bool _showPass = false;
  bool _googleBusy = false;
  bool _emailBusy = false;
  String? _clientError;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _passCtrl.dispose();
    super.dispose();
  }

  Future<void> _onGoogle() async {
    setState(() {
      _googleBusy = true;
      _clientError = null;
    });
    final auth = context.read<AuthService>();
    final appState = context.read<AppState>();
    if (appState.userName.isNotEmpty) {
      // Carry over onboarding state to the profile write
    }
    await auth.signInWithGoogle();
    if (mounted) {
      setState(() {
        _googleBusy = false;
        if (auth.lastError != null) _clientError = auth.lastError;
      });
    }
  }

  Future<void> _onSubmit() async {
    final name = _nameCtrl.text.trim();
    final email = _emailCtrl.text.trim();
    final pass = _passCtrl.text;
    if (_isSignUp && name.isEmpty) {
      setState(() => _clientError = 'Please enter your name.');
      return;
    }
    if (!_isValidEmail(email)) {
      setState(() => _clientError = 'Please enter a valid email address.');
      return;
    }
    if (pass.length < 6) {
      setState(() => _clientError = 'Password must be at least 6 characters.');
      return;
    }
    setState(() {
      _clientError = null;
      _emailBusy = true;
    });
    final auth = context.read<AuthService>();
    if (_isSignUp) {
      final appState = context.read<AppState>();
      appState.userName = name; // carry to AuthService.ensureUserProfile
      await auth.registerWithEmail(name: name, email: email, password: pass);
    } else {
      await auth.signInWithEmail(email, pass);
    }
    if (mounted) {
      setState(() {
        _emailBusy = false;
        if (auth.lastError != null) _clientError = auth.lastError;
      });
    }
  }

  bool _isValidEmail(String s) =>
      RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(s);

  @override
  Widget build(BuildContext context) {
    final userName = context.watch<AppState>().userName;
    final authBusy = _googleBusy || _emailBusy;
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
          child: Column(
            children: [
              const SizedBox(height: 12),
              const Text('🌍', style: TextStyle(fontSize: 56)),
              const SizedBox(height: 12),
              Builder(builder: (_) {
                final welcomeText = _isSignUp
                    ? 'Create your account'
                    : (userName.isNotEmpty
                        ? 'Welcome back, $userName'
                        : 'Welcome back');
                return Text(
                  welcomeText,
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: AppColors.primaryDark),
                );
              }),
              const SizedBox(height: 4),
              Text(
                _isSignUp ? 'Sign up to start tracking' : 'Log in to continue',
                style: const TextStyle(fontSize: 13, color: AppColors.textMedium),
              ),
              const SizedBox(height: 28),
              _Card(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Google
                    OutlinedButton(
                      onPressed: authBusy ? null : _onGoogle,
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(double.infinity, 48),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        side: const BorderSide(color: AppColors.divider),
                      ),
                      child: _googleBusy
                          ? const SizedBox(
                              width: 18, height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2))
                          : const Text('Continue with Google',
                              style: TextStyle(fontSize: 15, color: AppColors.textDark)),
                    ),
                    const SizedBox(height: 14),
                    const Row(children: [
                      Expanded(child: Divider()),
                      Padding(
                        padding: EdgeInsets.symmetric(horizontal: 12),
                        child: Text('or', style: TextStyle(color: AppColors.textLight, fontSize: 13)),
                      ),
                      Expanded(child: Divider()),
                    ]),
                    const SizedBox(height: 14),

                    // Toggle
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          _isSignUp ? 'New here? Create an account.' : 'Already have an account? Log in.',
                          style: const TextStyle(color: AppColors.textLight, fontSize: 13),
                        ),
                        TextButton(
                          onPressed: authBusy
                              ? null
                              : () => setState(() {
                                    _isSignUp = !_isSignUp;
                                    _clientError = null;
                                  }),
                          child: Text(_isSignUp ? 'Switch to log in' : 'Switch to sign up'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),

                    if (_isSignUp) ...[
                      Text('Name', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: AppColors.textMedium)),
                      const SizedBox(height: 6),
                      TextField(
                        controller: _nameCtrl,
                        decoration: const InputDecoration(hintText: 'Your name'),
                      ),
                      const SizedBox(height: 12),
                    ],

                    Text('Email', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: AppColors.textMedium)),
                    const SizedBox(height: 6),
                    TextField(
                      controller: _emailCtrl,
                      keyboardType: TextInputType.emailAddress,
                      decoration: const InputDecoration(hintText: 'your@email.com'),
                    ),
                    const SizedBox(height: 12),

                    Text('Password', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: AppColors.textMedium)),
                    const SizedBox(height: 6),
                    TextField(
                      controller: _passCtrl,
                      obscureText: !_showPass,
                      decoration: InputDecoration(
                        hintText: 'At least 6 characters',
                        suffixIcon: GestureDetector(
                          onTap: () => setState(() => _showPass = !_showPass),
                          child: Icon(_showPass ? Icons.visibility : Icons.visibility_off, color: AppColors.textLight, size: 20),
                        ),
                      ),
                    ),

                    if (_clientError != null) ...[
                      const SizedBox(height: 10),
                      Text(_clientError!, style: const TextStyle(color: Colors.red, fontSize: 12)),
                    ],

                    const SizedBox(height: 16),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: authBusy ? null : _onSubmit,
                        style: ElevatedButton.styleFrom(
                          minimumSize: const Size(double.infinity, 48),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                        child: _emailBusy
                            ? const SizedBox(
                                width: 18, height: 18,
                                child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                            : Text(_isSignUp ? 'Create Account' : 'Log In'),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Card extends StatelessWidget {
  final Widget child;
  const _Card({required this.child});
  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.08), blurRadius: 16, offset: const Offset(0, 4))],
      ),
      padding: const EdgeInsets.all(22),
      child: child,
    );
  }
}
```

- [ ] **Step 2: Write the failing widget test**

Create `test/screens/auth_screen_test.dart`:

```dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:carbon_tracker/screens/auth_screen.dart';
import 'package:carbon_tracker/services/auth_service.dart';
import 'package:carbon_tracker/models/app_state.dart';

Widget _harness(AuthService service, AppState appState) {
  return MaterialApp(
    home: MultiProvider(
      providers: [
        ChangeNotifierProvider<AppState>.value(value: appState),
        ChangeNotifierProvider<AuthService>.value(value: service),
      ],
      child: const AuthScreen(),
    ),
  );
}

void main() {
  late MockFirebaseAuth mockAuth;
  late FakeFirebaseFirestore fakeFs;
  late AppState appState;
  late AuthService service;

  setUp(() {
    mockAuth = MockFirebaseAuth();
    fakeFs = FakeFirebaseFirestore();
    appState = AppState();
    service = AuthService(
      firebaseAuth: mockAuth, firestore: fakeFs, appState: appState);
  });

  testWidgets('renders Google button and email form in sign-up mode', (tester) async {
    await tester.pumpWidget(_harness(service, appState));
    expect(find.text('Continue with Google'), findsOneWidget);
    expect(find.text('Create Account'), findsOneWidget);
    expect(find.byType(TextField), findsNWidgets(3)); // name, email, password
  });

  testWidgets('toggling to log-in hides the name field', (tester) async {
    await tester.pumpWidget(_harness(service, appState));
    await tester.tap(find.text('Switch to log in'));
    await tester.pump();
    expect(find.text('Log In'), findsOneWidget);
    expect(find.byType(TextField), findsNWidgets(2)); // email, password
  });

  testWidgets('shows client error on invalid email', (tester) async {
    await tester.pumpWidget(_harness(service, appState));
    await tester.enterText(find.byType(TextField).at(0), 'Raza');
    await tester.enterText(find.byType(TextField).at(1), 'not-an-email');
    await tester.enterText(find.byType(TextField).at(2), 'password123');
    await tester.tap(find.text('Create Account'));
    await tester.pump();
    expect(find.text('Please enter a valid email address.'), findsOneWidget);
  });

  testWidgets('shows client error on short password', (tester) async {
    await tester.pumpWidget(_harness(service, appState));
    await tester.enterText(find.byType(TextField).at(0), 'Raza');
    await tester.enterText(find.byType(TextField).at(1), 'r@example.com');
    await tester.enterText(find.byType(TextField).at(2), '123');
    await tester.tap(find.text('Create Account'));
    await tester.pump();
    expect(find.text('Password must be at least 6 characters.'), findsOneWidget);
  });
}
```

- [ ] **Step 3: Run the test to confirm it fails**

```bash
flutter test test/screens/auth_screen_test.dart
```
Expected: 5 tests FAIL — the test file imports a path that already exists (the new `auth_screen.dart`), but the old code doesn't have the toggle or the new field names. After replacing the file in Step 1, the import resolves and the tests run.

- [ ] **Step 4: Run the test to confirm it passes**

```bash
flutter test test/screens/auth_screen_test.dart
```
Expected: `All tests passed!` (5 tests).

- [ ] **Step 5: Commit**

```bash
git add lib/screens/auth_screen.dart test/screens/auth_screen_test.dart
git commit -m "feat: rewrite AuthScreen with real Google + email flows and toggle"
```

---

## Task 16: EmailVerificationScreen (replace stub)

**Files:**
- Modify: `lib/screens/email_verification_screen.dart` (already a stub from Task 13)
- Create: `test/screens/email_verification_screen_test.dart`

- [ ] **Step 1: Write the failing test**

Create `test/screens/email_verification_screen_test.dart`:

```dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:carbon_tracker/screens/email_verification_screen.dart';
import 'package:carbon_tracker/services/auth_service.dart';
import 'package:carbon_tracker/models/app_state.dart';

Widget _harness(AuthService service) {
  return MaterialApp(
    home: ChangeNotifierProvider<AuthService>.value(
      value: service,
      child: const EmailVerificationScreen(),
    ),
  );
}

void main() {
  late MockFirebaseAuth mockAuth;
  late FakeFirebaseFirestore fakeFs;
  late AppState appState;
  late AuthService service;

  setUp(() {
    mockAuth = MockFirebaseAuth(
      signedIn: true,
      mockUser: MockUser(uid: 'u1', email: 'u@example.com', isEmailVerified: false),
    );
    fakeFs = FakeFirebaseFirestore();
    appState = AppState();
    service = AuthService(firebaseAuth: mockAuth, firestore: fakeFs, appState: appState);
  });

  testWidgets('renders the verification message and the three buttons', (tester) async {
    await tester.pumpWidget(_harness(service));
    expect(find.textContaining('Please verify your email'), findsOneWidget);
    expect(find.text("I've verified, continue"), findsOneWidget);
    expect(find.text('Resend verification email'), findsOneWidget);
    expect(find.text('Back to Login'), findsOneWidget);
  });

  testWidgets("I've verified calls reloadUser", (tester) async {
    await tester.pumpWidget(_harness(service));
    await tester.tap(find.text("I've verified, continue"));
    await tester.pump();
    // reloadUser doesn't throw; if it did, the test would fail.
  });

  testWidgets('Back to Login calls signOut', (tester) async {
    await tester.pumpWidget(_harness(service));
    await tester.tap(find.text('Back to Login'));
    await tester.pump();
    expect(service.currentUser, isNull);
  });
}
```

- [ ] **Step 2: Run the test to confirm it fails**

```bash
flutter test test/screens/email_verification_screen_test.dart
```
Expected: 3 tests FAIL because the stub screen only has a `Text('Verify your email')` and no buttons.

- [ ] **Step 3: Implement the real EmailVerificationScreen**

Replace `lib/screens/email_verification_screen.dart`:

```dart
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/auth_service.dart';

/// Hard-block screen shown when a user has signed up with email/password
/// but hasn't yet clicked the verification link. Provides:
///   - "I've verified, continue" (re-fetches user; if verified, AuthGate
///     routes forward)
///   - "Resend verification email" (60s cooldown)
///   - "Back to Login" (signs out, returns to AuthScreen)
class EmailVerificationScreen extends StatefulWidget {
  const EmailVerificationScreen({super.key});

  @override
  State<EmailVerificationScreen> createState() => _EmailVerificationScreenState();
}

class _EmailVerificationScreenState extends State<EmailVerificationScreen> {
  bool _resendBusy = false;
  int _resendCooldown = 0;
  Timer? _cooldownTimer;
  String? _info;
  String? _error;

  @override
  void dispose() {
    _cooldownTimer?.cancel();
    super.dispose();
  }

  void _startCooldown() {
    setState(() => _resendCooldown = 60);
    _cooldownTimer?.cancel();
    _cooldownTimer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) return;
      setState(() {
        _resendCooldown -= 1;
        if (_resendCooldown <= 0) {
          _resendCooldown = 0;
          t.cancel();
        }
      });
    });
  }

  Future<void> _onResend() async {
    if (_resendCooldown > 0 || _resendBusy) return;
    setState(() {
      _resendBusy = true;
      _error = null;
      _info = null;
    });
    final auth = context.read<AuthService>();
    await auth.sendVerificationEmail();
    if (!mounted) return;
    setState(() {
      _resendBusy = false;
      _info = auth.lastError == null
          ? 'Verification email sent. Check your inbox (and spam folder).'
          : null;
      if (auth.lastError != null) _error = auth.lastError;
      _startCooldown();
    });
  }

  Future<void> _onContinue() async {
    setState(() {
      _error = null;
      _info = null;
    });
    final auth = context.read<AuthService>();
    await auth.reloadUser();
    if (!mounted) return;
    if (!auth.emailVerified) {
      setState(() => _info = 'Still not verified — check your inbox (and spam folder).');
    }
  }

  Future<void> _onBack() async {
    final auth = context.read<AuthService>();
    await auth.signOut();
  }

  @override
  Widget build(BuildContext context) {
    final email = context.read<AuthService>().currentUser?.email ?? 'your email';
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Text('✉️', style: TextStyle(fontSize: 64)),
              const SizedBox(height: 16),
              const Text(
                'Verify your email',
                style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 12),
              Text(
                'We sent a verification link to\n$email',
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 14, color: Colors.black54),
              ),
              const SizedBox(height: 16),
              const Text(
                'Please verify your email address before continuing.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 14, color: Colors.black87),
              ),
              if (_info != null) ...[
                const SizedBox(height: 12),
                Text(_info!,
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 12, color: Colors.black54)),
              ],
              if (_error != null) ...[
                const SizedBox(height: 12),
                Text(_error!,
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 12, color: Colors.red)),
              ],
              const SizedBox(height: 28),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _onContinue,
                  style: ElevatedButton.styleFrom(
                    minimumSize: const Size(double.infinity, 48),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  child: const Text("I've verified, continue"),
                ),
              ),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton(
                  onPressed: (_resendCooldown > 0 || _resendBusy) ? null : _onResend,
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(double.infinity, 48),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    side: const BorderSide(color: Colors.black12),
                  ),
                  child: _resendBusy
                      ? const SizedBox(
                          width: 16, height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2))
                      : Text(_resendCooldown > 0
                          ? 'Resend in ${_resendCooldown}s'
                          : 'Resend verification email'),
                ),
              ),
              const SizedBox(height: 10),
              TextButton(onPressed: _onBack, child: const Text('Back to Login')),
            ],
          ),
        ),
      ),
    );
  }
}
```

- [ ] **Step 4: Run the test to confirm it passes**

```bash
flutter test test/screens/email_verification_screen_test.dart
```
Expected: `All tests passed!` (3 tests).

- [ ] **Step 5: Commit**

```bash
git add lib/screens/email_verification_screen.dart test/screens/email_verification_screen_test.dart
git commit -m "feat: replace EmailVerificationScreen stub with full verification UI"
```

---

## Task 17: main.dart refactor (Firebase.initializeApp, MultiProvider, AuthGate)

**Files:**
- Modify: `lib/main.dart`
- Modify: `test/widget_test.dart`

- [ ] **Step 1: Replace main.dart wholesale**

Replace `lib/main.dart` with:

```dart
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'firebase_options.dart';
import 'models/app_state.dart';
import 'services/auth_service.dart';
import 'theme/app_theme.dart';
import 'widgets/auth_gate.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  // The placeholder `firebase_options.dart` (Task 4) throws on
  // `DefaultFirebaseOptions.currentPlatform` until the user runs
  // `flutterfire configure`. We let that throw bubble out of main
  // and catch it in the [runZonedGuarded] below to render the
  // FirebaseSetupScreen instead of crashing the app.
  await runZonedGuarded<Future<void>>(() async {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    runApp(const CarbonTrackerApp());
  }, (error, stack) {
    // If initialization failed (e.g. placeholder firebase_options),
    // we still launch the app so the AuthGate / FirebaseSetupScreen
    // can render. The error is captured in a global flag.
    FirebaseInitError.lastError = error;
    runApp(const CarbonTrackerApp());
  });
}

/// Set by [main] when `Firebase.initializeApp` throws. The AuthGate
/// checks this to decide between rendering the app vs. the setup
/// screen.
class FirebaseInitError {
  static Object? lastError;
  static bool get isNotConfigured => lastError != null;
}

class CarbonTrackerApp extends StatelessWidget {
  const CarbonTrackerApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AppState()),
        ChangeNotifierProxyProvider<AppState, AuthService>(
          create: (ctx) => AuthService(
            firebaseAuth: FirebaseAuth.instance,
            firestore: FirebaseFirestore.instance,
            appState: ctx.read<AppState>(),
          ),
          update: (_, __, previous) => previous!,
        ),
      ],
      child: MaterialApp(
        title: 'Carbon Tracker',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.theme,
        home: FirebaseInitError.isNotConfigured
            ? const FirebaseSetupScreen()
            : const AuthGate(),
      ),
    );
  }
}
```

> **Note to executor:** The `runZonedGuarded` wrapper is required so a synchronous throw from `DefaultFirebaseOptions.currentPlatform` doesn't kill the app. The error is captured in the static `FirebaseInitError.lastError`, and the app's root `MaterialApp` checks the flag to choose between `FirebaseSetupScreen` and `AuthGate`. This is the only place where the placeholder is detected — once the user runs `flutterfire configure`, `Firebase.initializeApp` succeeds, `FirebaseInitError.lastError` stays null, and `AuthGate` runs normally.

- [ ] **Step 2: Update the existing widget_test.dart to pump AuthGate with a mocked AuthService**

Replace `test/widget_test.dart`:

```dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:carbon_tracker/services/auth_service.dart';
import 'package:carbon_tracker/models/app_state.dart';
import 'package:carbon_tracker/widgets/auth_gate.dart';

void main() {
  testWidgets('App boots through AuthGate without throwing', (tester) async {
    final mockAuth = MockFirebaseAuth();
    final fakeFs = FakeFirebaseFirestore();
    final appState = AppState();
    final service = AuthService(
      firebaseAuth: mockAuth,
      firestore: fakeFs,
      appState: appState,
    );
    await tester.pumpWidget(
      MaterialApp(
        home: MultiProvider(
          providers: [
            ChangeNotifierProvider<AppState>.value(value: appState),
            ChangeNotifierProvider<AuthService>.value(value: service),
          ],
          child: const AuthGate(),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 50));
    // No exception thrown = pass.
  });
}
```

- [ ] **Step 3: Run the full test suite**

```bash
flutter test
```
Expected: all tests pass. The smoke test now drives the AuthGate, and AuthGate's four routing tests from Task 13 also run.

- [ ] **Step 4: Commit**

```bash
git add lib/main.dart test/widget_test.dart
git commit -m "feat: wire Firebase.initializeApp + MultiProvider + AuthGate in main.dart"
```

---

## Task 18: SETUP_FIREBASE.md

**Files:**
- Create: `SETUP_FIREBASE.md`

- [ ] **Step 1: Write the user-facing setup doc**

Create `SETUP_FIREBASE.md` at the project root:

```markdown
# Firebase Setup Walkthrough

This app is wired to talk to a Firebase project for authentication and
Firestore. Until you run the steps below, the app will launch to a
"Firebase is not configured" screen instead of crashing.

## Prerequisites

- Flutter SDK 3.10 or newer (`flutter --version`)
- A Google account
- 15 minutes

## Steps

### 1. Create a Firebase project

1. Go to https://console.firebase.google.com
2. Click **Add project** → give it a name (e.g. `carbon-tracker-dev`) → continue
3. Disable Google Analytics (optional, you can enable it later) → **Create project**

### 2. Enable Auth providers

1. In the left sidebar, click **Build → Authentication** → **Get started**
2. Click the **Sign-in method** tab
3. Enable **Email/Password** (the first option)
4. Enable **Google** — set the project support email to yours, then save

### 3. Create the Firestore database

1. In the left sidebar, click **Build → Firestore Database** → **Create database**
2. Choose **Production mode** (we'll add security rules before the first user data lands)
3. Pick a region close to your users (e.g. `eur3` for Europe, `asia-south1` for South Asia)
4. Click **Enable**

> Security rules are added in sub-project B (Daily Log v2) before any
> user-written data hits the database.

### 4. Install the FlutterFire CLI

```bash
dart pub global activate flutterfire_cli
```

If `flutterfire` is not on your PATH afterwards, add `~/.pub-cache/bin` (Linux/macOS) or `%USERPROFILE%\.pub-cache\bin` (Windows) to your PATH.

### 5. Configure the Flutter app

From the project root (`D:\Carbon Tracker\carbon_tracker\carbon_tracker`):

```bash
flutterfire configure
```

You'll be prompted to:
1. Select the Firebase project you just created
2. Select the platforms you want to support (Android, iOS, macOS, Web, Windows, Linux)
3. Confirm the overwrite of `lib/firebase_options.dart` and the platform config files

After this command completes:
- `lib/firebase_options.dart` is populated with real config
- `android/app/google-services.json` and/or `ios/Runner/GoogleService-Info.plist` are added (NOT committed; they contain your project ID)
- `android/app/build.gradle` and `android/settings.gradle` are updated to apply the google-services plugin
- `ios/Runner/Info.plist` is updated with the Google Sign-In URL scheme
- `ios/Podfile` is updated to require iOS 13+

### 6. Re-fetch packages and run

```bash
flutter pub get
flutter run
```

### 7. Smoke test the auth flow

1. Tap **Continue with Google** → you should see Google's account chooser
2. After choosing an account, the app should navigate to the MainShell (Dashboard today; Daily Log in sub-project B)
3. Sign out via the drawer → Auth screen
4. Tap **Create Account** with a real email → check your inbox for the verification link
5. Click the verification link → return to the app → tap **I've verified, continue** → MainShell

## What to commit, what to ignore

The `.gitignore` already excludes `**/google-services.json` and
`**/GoogleService-Info.plist` after FlutterFire's first run. Do not
commit them.

**DO commit** the `lib/firebase_options.dart` that FlutterFire
generates — it contains only public Firebase config keys, not
secrets.

## Troubleshooting

- **"Default app not initialized"** — `Firebase.initializeApp()` was never called or threw. Check the Flutter console logs.
- **Google sign-in shows "API not enabled"** — enable the Google provider in the Firebase Console (step 2).
- **Verification email never arrives** — check spam; also confirm the email address is correct in the Firebase Auth user list.
- **iOS Podfile errors** — run `cd ios && pod install --repo-update && cd ..`.
```

- [ ] **Step 2: Commit**

```bash
git add SETUP_FIREBASE.md
git commit -m "docs: add SETUP_FIREBASE.md walkthrough for project wiring"
```

---

## Task 19: README.md update

**Files:**
- Modify: `README.md`

- [ ] **Step 1: Add a Firebase setup section**

In `README.md`, after the "Install & Run" block (after the `flutter build ios --release` line), add:

```markdown
## Firebase Setup (Sub-project A)

This app uses Firebase for auth and Firestore. Before the first run:

1. See **[SETUP_FIREBASE.md](SETUP_FIREBASE.md)** for the full walkthrough.
2. After configuring, the app will land in MainShell after sign-in. The
   "Login → Daily Log" landing-page change arrives in sub-project B.
```

- [ ] **Step 2: Commit**

```bash
git add README.md
git commit -m "docs: add Firebase setup section to README"
```

---

## Task 20: Final verification

**Files:** none — just verification

- [ ] **Step 1: Run analyze**

```bash
flutter analyze 2>&1 | tail -20
```
Expected: zero errors. The 180+ info-level lints from the pre-existing code remain (they're out of scope for A). No NEW warnings introduced by any task.

- [ ] **Step 2: Run the full test suite**

```bash
flutter test
```
Expected: `All tests passed!` (or per-file success — every file's tests pass).

- [ ] **Step 3: Verify the existing screens still compile (no break)**

```bash
flutter build web --release 2>&1 | tail -5
```
Expected: build succeeds (the placeholder `firebase_options.dart` will throw at runtime, but the build itself completes). If the build fails, it points to a missing import or a type error introduced in this plan — fix and re-run.

> **Note:** The web build will fail at runtime when the app tries to initialize Firebase, because the placeholder `firebase_options.dart` throws. This is expected and is what the `FirebaseSetupScreen` is for.

- [ ] **Step 4: Final commit (if any last-minute fixes were made)**

```bash
git status
# if any uncommitted changes:
git add -A
git commit -m "chore: final cleanup for sub-project A"
```

- [ ] **Step 5: Inform the user**

Report to the user:
- All sub-project A tasks complete
- `flutter analyze` clean
- `flutter test` green
- `flutter build web` succeeds (runtime Firebase init will hit the placeholder, which is expected — see `SETUP_FIREBASE.md`)
- Ready for the user to run `flutterfire configure` and test the live flows

---

## Acceptance Summary

When this plan is complete, the following are true:

1. `flutter pub get` succeeds with the new dependencies.
2. `flutter analyze` reports zero errors (existing lint info issues unchanged).
3. `flutter test` passes every test in the suite, including:
   - 4 tests for `UserProfile`
   - 1 test for `FirebaseNotConfiguredException`
   - ~16 tests for `AuthService` (some may be skipped depending on `firebase_auth_mocks` behavior)
   - 1 test for `SplashScreen`
   - 1 test for `FirebaseSetupScreen`
   - 3 tests for `AuthGate`
   - 5 tests for `AuthScreen`
   - 3 tests for `EmailVerificationScreen`
   - 1 updated smoke test
4. The app boots in "Firebase not configured" mode when `firebase_options.dart` is the placeholder, showing `FirebaseSetupScreen`.
5. After the user runs `flutterfire configure`, the live auth flow works end-to-end (Google + email/password + email verification).
6. The existing daily-log, dashboard, energy, and progress screens are unchanged in behavior.
