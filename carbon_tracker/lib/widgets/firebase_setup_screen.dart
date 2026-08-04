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
