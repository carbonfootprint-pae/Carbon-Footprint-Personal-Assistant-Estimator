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

  // Unmount the widget tree after each test so infinite-running
  // AnimationControllers (e.g. the breathing AppLogo) dispose cleanly
  // and don't trigger "Timer is still pending" failures.
  tearDown(() async {});

  testWidgets('renders Google button and email form in sign-up mode',
      (tester) async {
    await tester.pumpWidget(_harness(service, appState));
    expect(find.text('Continue with Google'), findsOneWidget);
    expect(find.text('Create Account'), findsOneWidget);
    expect(find.byType(TextField), findsNWidgets(3));
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 1));
  });

  testWidgets('toggling to log-in hides the name field', (tester) async {
    await tester.pumpWidget(_harness(service, appState));
    await tester.tap(find.text('Switch to log in'));
    await tester.pump();
    expect(find.text('Log In'), findsOneWidget);
    expect(find.byType(TextField), findsNWidgets(2));
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 1));
  });

  testWidgets('auth mode toggle does not overflow on a narrow phone',
      (tester) async {
    tester.view.physicalSize = const Size(320, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(_harness(service, appState));
    await tester.pump();

    expect(tester.takeException(), isNull);
    expect(find.text('Switch to log in'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 1));
  });

  testWidgets('shows client error on invalid email', (tester) async {
    await tester.pumpWidget(_harness(service, appState));
    await tester.enterText(find.byType(TextField).at(0), 'Raza');
    await tester.enterText(find.byType(TextField).at(1), 'not-an-email');
    await tester.enterText(find.byType(TextField).at(2), 'password123');
    await tester.ensureVisible(find.text('Create Account'));
    await tester.pump();
    await tester.tap(find.text('Create Account'));
    await tester.pump();
    expect(find.text('Please enter a valid email address.'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 1));
  });

  testWidgets('shows client error on short password', (tester) async {
    await tester.pumpWidget(_harness(service, appState));
    await tester.enterText(find.byType(TextField).at(0), 'Raza');
    await tester.enterText(find.byType(TextField).at(1), 'r@example.com');
    await tester.enterText(find.byType(TextField).at(2), '123');
    await tester.ensureVisible(find.text('Create Account'));
    await tester.pump();
    await tester.tap(find.text('Create Account'));
    await tester.pump();
    expect(
        find.text('Password must be at least 6 characters.'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 1));
  });
}
