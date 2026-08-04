import 'package:firebase_auth/firebase_auth.dart' as fb;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/app_state.dart';
import '../services/auth_service.dart';
import '../screens/auth_screen.dart';
import '../screens/email_verification_screen.dart';
import '../screens/main_shell.dart';
import '../screens/onboarding_screen.dart';
import 'main_shell_tab_controller.dart';
import 'splash_screen.dart';

/// Drives app routing from the Firebase Auth state. Wraps the app
/// at the top of main.dart. Renders one of:
///   - [SplashScreen] while the auth stream resolves OR while
///     user data (logs/flights/energy) is being loaded for the
///     just-signed-in user
///   - [OnboardingScreen] if no user is signed in and the user has
///     never completed onboarding
///   - [AuthScreen] if no user is signed in but onboarding is done
///     (i.e. they just signed out)
///   - [EmailVerificationScreen] if signed in but not verified
///   - [MainShell] if signed in, verified, and their data is loaded
///
/// The premium "premium feel" comes from the per-screen entry animations
/// ([FadeInSlide] in onboarding/auth, [AnimatedSwitcher] in [MainShell],
/// [CountUp] in counters). Top-level route changes are direct widget
/// returns to keep the existing widget test contract intact.
class AuthGate extends StatefulWidget {
  const AuthGate({super.key});

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  /// Uid whose data has been pushed into [AppState] already. A null value
  /// means "not loaded" (initial state or after sign-out). When a verified
  /// user appears whose uid differs from this value, the gate triggers a
  /// reload and shows [SplashScreen] until it completes.
  String? _loadedForUid;

  /// Shared notifier that lets any descendant switch the [MainShell]
  /// tab. Created here so it lives for the lifetime of [AuthGate]
  /// and survives MainShell rebuilds.
  late final ValueNotifier<int> _shellTab = ValueNotifier<int>(1);

  @override
  void dispose() {
    _shellTab.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.read<AuthService>();
    final appState = context.watch<AppState>();

    return StreamBuilder<fb.User?>(
      stream: auth.userChanges,
      builder: (context, snapshot) {
        // Mirror the auth state into AppState. This must happen via a
        // post-frame callback so the notifyListeners() it triggers
        // doesn't fire mid-build.
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (snapshot.hasData && snapshot.data != null) {
            appState.setAuthMirror(snapshot.data, snapshot.data!.emailVerified);
            appState.setUid(snapshot.data!.uid);
          } else if (snapshot.connectionState == ConnectionState.active ||
              snapshot.connectionState == ConnectionState.done) {
            appState.setAuthMirror(null, false);
            appState.setUid(null);
          }
        });

        // When the auth mirror flips off, drop the loaded-uid so the next
        // sign-in triggers a fresh load.
        if (!appState.isLoggedIn && _loadedForUid != null) {
          _loadedForUid = null;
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

        // Verified + signed in. Make sure Firestore data is loaded.
        if (_loadedForUid != user.uid) {
          _kickoffLoad(user.uid);
          return const SplashScreen();
        }
        return MainShellTabControllerProvider(
          controller: MainShellTabController(
            onGoTo: (i) => _shellTab.value = i,
          ),
          child: MainShell(tabNotifier: _shellTab),
        );
      },
    );
  }

  void _kickoffLoad(String uid) {
    final auth = context.read<AuthService>();
    final appState = context.read<AppState>();
    appState.setUid(uid);
    auth.loadUserData(uid).whenComplete(() {
      if (!mounted) return;
      setState(() => _loadedForUid = uid);
    });
  }
}
