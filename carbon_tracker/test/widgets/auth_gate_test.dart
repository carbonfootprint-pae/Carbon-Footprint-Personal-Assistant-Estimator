import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:carbon_tracker/widgets/auth_gate.dart';
import 'package:carbon_tracker/widgets/splash_screen.dart';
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

  Future<void> dispose(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 1));
  }

  testWidgets('routes to OnboardingScreen when no user and never onboarded',
      (tester) async {
    final service = AuthService(
      firebaseAuth: MockFirebaseAuth(),
      firestore: fakeFs,
      appState: appState,
    );
    await tester.pumpWidget(_harness(service, appState));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.byType(OnboardingScreen), findsOneWidget);
    await dispose(tester);
  });

  testWidgets('routes to AuthScreen when no user but already onboarded',
      (tester) async {
    appState.completeOnboarding('Raza', 3);
    final service = AuthService(
      firebaseAuth: MockFirebaseAuth(),
      firestore: fakeFs,
      appState: appState,
    );
    await tester.pumpWidget(_harness(service, appState));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.byType(AuthScreen), findsOneWidget);
    await dispose(tester);
  });

  testWidgets('completing onboarding replaces it with AuthScreen',
      (tester) async {
    final service = AuthService(
      firebaseAuth: MockFirebaseAuth(),
      firestore: fakeFs,
      appState: appState,
    );
    await tester.pumpWidget(_harness(service, appState));
    await tester.pump(const Duration(milliseconds: 100));

    await tester.enterText(find.byType(TextField), 'Raza');
    await tester.ensureVisible(find.byType(ElevatedButton));
    await tester.tap(find.byType(ElevatedButton));
    await tester.pump();

    expect(find.byType(OnboardingScreen), findsNothing);
    expect(find.byType(AuthScreen), findsOneWidget);
    expect(appState.hasOnboarded, isTrue);
    await dispose(tester);
  });

  testWidgets('successful email registration shows verification screen',
      (tester) async {
    appState.completeOnboarding('Raza', 3);
    final auth = MockFirebaseAuth(
      mockUser: MockUser(
        uid: 'new-user',
        email: 'new@example.com',
        isEmailVerified: false,
      ),
      verifyEmailAutomatically: false,
    );
    final service = AuthService(
      firebaseAuth: auth,
      firestore: fakeFs,
      appState: appState,
    );
    await tester.pumpWidget(_harness(service, appState));
    await tester.pump(const Duration(milliseconds: 100));

    await tester.enterText(find.byType(TextField).at(0), 'New User');
    await tester.enterText(find.byType(TextField).at(1), 'new@example.com');
    await tester.enterText(find.byType(TextField).at(2), 'password123');
    await tester.ensureVisible(find.text('Create Account'));
    await tester.tap(find.text('Create Account'));
    await tester.pumpAndSettle();

    expect(find.byType(EmailVerificationScreen), findsOneWidget);
    await dispose(tester);
  });

  testWidgets('successful email login leaves the auth screen', (tester) async {
    appState.completeOnboarding('Raza', 3);
    final auth = MockFirebaseAuth(
      mockUser: MockUser(
        uid: 'existing-user',
        email: 'existing@example.com',
        isEmailVerified: true,
      ),
    );
    final service = AuthService(
      firebaseAuth: auth,
      firestore: fakeFs,
      appState: appState,
    );
    await tester.pumpWidget(_harness(service, appState));
    await tester.pump(const Duration(milliseconds: 100));

    await tester.tap(find.text('Switch to log in'));
    await tester.pump();
    await tester.enterText(
        find.byType(TextField).at(0), 'existing@example.com');
    await tester.enterText(find.byType(TextField).at(1), 'password123');
    await tester.ensureVisible(find.text('Log In'));
    await tester.tap(find.text('Log In'));
    await tester.pumpAndSettle();

    expect(find.byType(AuthScreen), findsNothing);
    expect(find.byType(MainShell), findsOneWidget);
    await dispose(tester);
  });

  testWidgets('successful Google sign-in leaves the auth screen',
      (tester) async {
    appState.completeOnboarding('Raza', 3);
    final auth = MockFirebaseAuth(
      mockUser: MockUser(
        uid: 'google-user',
        email: 'google@example.com',
        isEmailVerified: true,
      ),
    );
    final service = AuthService(
      firebaseAuth: auth,
      firestore: fakeFs,
      appState: appState,
      googleCredentialProvider: () async =>
          GoogleAuthProvider.credential(idToken: 'test-id-token'),
    );
    await tester.pumpWidget(_harness(service, appState));
    await tester.pump(const Duration(milliseconds: 100));

    await tester.tap(find.text('Continue with Google'));
    await tester.pumpAndSettle();

    expect(find.byType(AuthScreen), findsNothing);
    expect(find.byType(MainShell), findsOneWidget);
    await dispose(tester);
  });

  testWidgets('routes to MainShell when user is signed in and verified',
      (tester) async {
    final verifiedAuth = MockFirebaseAuth(signedIn: true);
    final service = AuthService(
      firebaseAuth: verifiedAuth,
      firestore: fakeFs,
      appState: appState,
    );
    await tester.pumpWidget(_harness(service, appState));
    await tester.pumpAndSettle();
    expect(find.byType(MainShell), findsOneWidget);
    await dispose(tester);
  });

  testWidgets('routes to EmailVerificationScreen when user is unverified',
      (tester) async {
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
    await dispose(tester);
  });

  testWidgets(
      'shows Splash while user data is loading, then MainShell after',
      (tester) async {
    final loadCompleter = Completer<void>();
    final verifiedAuth = MockFirebaseAuth(signedIn: true);
    final service = AuthService(
      firebaseAuth: verifiedAuth,
      firestore: fakeFs,
      appState: appState,
      userDataLoader: (_) => loadCompleter.future,
    );
    await tester.pumpWidget(_harness(service, appState));
    await tester.pump();
    await tester.pump();
    expect(find.byType(SplashScreen), findsOneWidget);
    expect(find.byType(MainShell), findsNothing);
    loadCompleter.complete();
    await tester.pumpAndSettle();
    expect(find.byType(MainShell), findsOneWidget);
    expect(find.byType(SplashScreen), findsNothing);
    await dispose(tester);
  });
}
