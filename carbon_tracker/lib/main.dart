import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'firebase_options.dart';
import 'models/app_state.dart';
import 'services/auth_service.dart';
import 'services/chat_service.dart';
import 'theme/app_theme.dart';
import 'widgets/auth_gate.dart';
import 'widgets/firebase_setup_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
  } catch (error) {
    FirebaseInitError.lastError = error;
  }

  runApp(const CarbonTrackerApp());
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
        ChangeNotifierProvider(
          create: (_) => AppState(
            firestore: FirebaseInitError.isNotConfigured
                ? null
                : FirebaseFirestore.instance,
          ),
        ),
        ChangeNotifierProxyProvider<AppState, AuthService>(
          create: (ctx) => AuthService(
            firebaseAuth: FirebaseAuth.instance,
            firestore: FirebaseFirestore.instance,
            appState: ctx.read<AppState>(),
          ),
          update: (_, __, previous) => previous!,
        ),
        // ChatService depends on the signed-in uid (from AuthService)
        // and the AppState. Rebuild whenever either changes; if no
        // user is signed in, the AI Coach tab won't be visible, so
        // pass a sentinel uid — calls will fail-fast with a clear
        // error and the screen can show "Sign in to chat".
        ProxyProvider2<AuthService, AppState, ChatService>(
          update: (_, auth, appState, previous) {
            final uid = auth.currentUser?.uid ?? 'anonymous';
            if (previous == null || previous.uid != uid) {
              return ChatService(
                firestore: FirebaseFirestore.instance,
                appState: appState,
                uid: uid,
              );
            }
            return previous;
          },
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
