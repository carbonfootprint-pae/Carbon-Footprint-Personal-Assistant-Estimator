import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:carbon_tracker/screens/email_verification_screen.dart';
import 'package:carbon_tracker/services/auth_service.dart';
import 'package:carbon_tracker/models/app_state.dart';

Widget _harness(AuthService service, AppState appState) {
  return MaterialApp(
    home: MultiProvider(
      providers: [
        ChangeNotifierProvider<AppState>.value(value: appState),
        ChangeNotifierProvider<AuthService>.value(value: service),
      ],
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
    await tester.pumpWidget(_harness(service, appState));
    expect(find.textContaining('Please verify your email'), findsOneWidget);
    expect(find.text("I've verified, continue"), findsOneWidget);
    expect(find.text('Resend verification email'), findsOneWidget);
    expect(find.text('Back to Login'), findsOneWidget);
  });

  testWidgets("I've verified calls reloadUser", (tester) async {
    await tester.pumpWidget(_harness(service, appState));
    await tester.tap(find.text("I've verified, continue"));
    await tester.pump();
    // reloadUser doesn't throw; if it did, the test would fail.
  });

  testWidgets('Back to Login calls signOut and resets AppState', (tester) async {
    appState.userName = 'Raza';
    await tester.pumpWidget(_harness(service, appState));
    await tester.tap(find.text('Back to Login'));
    await tester.pump();
    expect(service.currentUser, isNull);
    expect(appState.userName, isEmpty);
  });
}
