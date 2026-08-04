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
