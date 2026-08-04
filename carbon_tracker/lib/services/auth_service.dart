import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart' as fb;
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../models/app_state.dart';
import '../models/models.dart';

typedef GoogleCredentialProvider = Future<fb.AuthCredential?> Function();
typedef UserProfileSynchronizer = Future<void> Function(
  fb.User user, {
  bool isNewUser,
  String? fallbackName,
});
typedef UserDataLoader = Future<void> Function(String uid);

/// Owns Firebase authentication and synchronizes the signed-in user's profile.
class AuthService extends ChangeNotifier {
  final fb.FirebaseAuth _auth;
  final FirebaseFirestore _fs;
  final AppState _appState;
  final GoogleSignIn _googleSignIn;
  late final GoogleCredentialProvider _googleCredentialProvider;
  late final UserProfileSynchronizer _profileSynchronizer;
  late final UserDataLoader _userDataLoader;

  fb.User? _currentUser;
  String? _lastError;
  bool _busy = false;

  AuthService({
    required fb.FirebaseAuth firebaseAuth,
    required FirebaseFirestore firestore,
    required AppState appState,
    GoogleSignIn? googleSignIn,
    GoogleCredentialProvider? googleCredentialProvider,
    UserProfileSynchronizer? profileSynchronizer,
    UserDataLoader? userDataLoader,
  })  : _auth = firebaseAuth,
        _fs = firestore,
        _appState = appState,
        _googleSignIn = googleSignIn ?? GoogleSignIn() {
    _googleCredentialProvider =
        googleCredentialProvider ?? _requestGoogleCredential;
    _profileSynchronizer = profileSynchronizer ?? _syncUserProfile;
    _userDataLoader = userDataLoader ?? _defaultLoadUserData;
    _currentUser = _auth.currentUser;
    // Hand AppState a callback that writes daily logs to the new
    // top-level collection. This decouples AppState from Firestore
    // (it just holds a function) and keeps all writes in one place.
    _appState.setTopLevelDailyLogWriter(persistDailyLog);
  }

  fb.User? get currentUser => _currentUser;
  bool get emailVerified => _currentUser?.emailVerified ?? false;
  String? get lastError => _lastError;
  bool get isBusy => _busy;

  Stream<fb.User?> get authStateChanges => _auth.authStateChanges();

  /// Also emits after profile and email-verification changes.
  Stream<fb.User?> get userChanges => _auth.userChanges();

  Future<fb.User?> signInWithGoogle() async {
    _clearError();
    _setBusy(true);
    try {
      final credential = await _googleCredentialProvider();
      if (credential == null) {
        return null;
      }

      final result = await _auth.signInWithCredential(credential);
      final user = result.user;
      if (user == null) {
        _setError('Google sign-in returned no user.');
        return null;
      }

      _currentUser = user;
      notifyListeners();
      unawaited(_profileSynchronizer(user));
      return user;
    } on fb.FirebaseAuthException catch (error) {
      _setError(mapError(error));
      return null;
    } on PlatformException catch (error, stack) {
      debugPrint(
        'Google Sign-In platform error: ${error.code}: ${error.message}',
      );
      debugPrintStack(stackTrace: stack);
      _setError(_mapGooglePlatformError(error));
      return null;
    } catch (error, stack) {
      debugPrint('Google Sign-In error: $error');
      debugPrintStack(stackTrace: stack);
      _setError('Google sign-in failed. Please try again.');
      return null;
    } finally {
      _setBusy(false);
    }
  }

  Future<fb.User?> signInWithEmail(String email, String password) async {
    _clearError();
    _setBusy(true);
    try {
      final result = await _auth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );
      final user = result.user;
      if (user == null) {
        _setError('Sign-in returned no user.');
        return null;
      }

      _currentUser = user;
      notifyListeners();
      unawaited(_profileSynchronizer(user));
      return user;
    } on fb.FirebaseAuthException catch (error) {
      _setError(mapError(error));
      return null;
    } catch (error, stack) {
      debugPrint('Email sign-in error: $error');
      debugPrintStack(stackTrace: stack);
      _setError('Something went wrong. Please try again.');
      return null;
    } finally {
      _setBusy(false);
    }
  }

  Future<fb.User?> registerWithEmail({
    required String name,
    required String email,
    required String password,
  }) async {
    _clearError();
    _setBusy(true);
    try {
      final result = await _auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );
      final user = result.user;
      if (user == null) {
        _setError('Account creation returned no user.');
        return null;
      }

      // Firebase Auth has succeeded at this point. Do not turn later profile
      // or Firestore failures into a false "account creation failed" result.
      _currentUser = user;
      notifyListeners();

      try {
        await user.updateDisplayName(name);
      } catch (error, stack) {
        debugPrint('Could not update the new user display name: $error');
        debugPrintStack(stackTrace: stack);
      }

      try {
        await user.sendEmailVerification();
      } on fb.FirebaseAuthException catch (error) {
        _setError(
          'Your account was created, but the verification email could not '
          'be sent: ${mapError(error)} Use Resend Verification Email to retry.',
        );
      } catch (error, stack) {
        debugPrint('Could not send the verification email: $error');
        debugPrintStack(stackTrace: stack);
        _setError(
          'Your account was created, but the verification email could not '
          'be sent. Use Resend Verification Email to retry.',
        );
      }

      unawaited(
        _profileSynchronizer(
          user,
          isNewUser: true,
          fallbackName: name,
        ),
      );
      return user;
    } on fb.FirebaseAuthException catch (error) {
      _setError(mapError(error));
      return null;
    } catch (error, stack) {
      debugPrint('Email registration error: $error');
      debugPrintStack(stackTrace: stack);
      _setError('Something went wrong. Please try again.');
      return null;
    } finally {
      _setBusy(false);
    }
  }

  Future<void> sendVerificationEmail() async {
    final user = _auth.currentUser;
    if (user == null) return;

    _clearError();
    try {
      await user.sendEmailVerification();
    } on fb.FirebaseAuthException catch (error) {
      _setError(mapError(error));
    } catch (error, stack) {
      debugPrint('Could not resend the verification email: $error');
      debugPrintStack(stackTrace: stack);
      _setError('Could not send the verification email. Please try again.');
    }
  }

  Future<void> reloadUser() async {
    final user = _auth.currentUser;
    if (user == null) return;

    await user.reload();
    await user.getIdToken(true);
    _currentUser = _auth.currentUser;
    notifyListeners();
  }

  Future<void> signOut() async {
    await _auth.signOut();
    _currentUser = null;
    _lastError = null;
    notifyListeners();
  }

  /// Loads the signed-in user's persisted data (logs, flights, energy)
  /// into [AppState]. Best-effort: a Firestore outage or rules issue must
  /// not break sign-in. The default implementation delegates to
  /// [AppState.loadUserData]; tests inject a stub via [UserDataLoader].
  Future<void> loadUserData(String uid) {
    return _userDataLoader(uid);
  }

  Future<void> _defaultLoadUserData(String uid) async {
    // Ensure AppState writes use the same Firestore instance we read from.
    _appState.attachFirestore(_fs, uid);
    await _appState.loadUserData(uid);
    // Top-level dailyLogs collection (new schema).
    final logs = await loadDailyLogs(uid);
    _appState.setDailyLogs(logs);
  }

  /// Writes a [DailyLog] to the top-level `dailyLogs` collection using
  /// the doc id `'$uid-${log.date}'` so the same user has at most one
  /// entry per calendar day. Re-saves overwrite cleanly.
  Future<void> persistDailyLog(String uid, DailyLog log) async {
    try {
      final data = log.toMap()..['uid'] = uid;
      await _fs
          .collection('dailyLogs')
          .doc('$uid-${log.date}')
          .set(data, SetOptions(merge: true));
    } catch (e, st) {
      debugPrint('Could not write daily log $uid/${log.date}: $e');
      debugPrintStack(stackTrace: st);
    }
  }

  /// Reads all daily logs owned by [uid] from the top-level
  /// `dailyLogs` collection. Malformed docs are skipped; a Firestore
  /// outage returns an empty list.
  Future<List<DailyLog>> loadDailyLogs(String uid) async {
    try {
      final snap = await _fs
          .collection('dailyLogs')
          .where('uid', isEqualTo: uid)
          .get();
      final out = <DailyLog>[];
      for (final doc in snap.docs) {
        final data = doc.data();
        data['date'] ??= doc.id.split('-').skip(1).join('-');
        try {
          out.add(DailyLog.fromMap(data));
        } catch (e, st) {
          debugPrint('Skipping malformed daily log ${doc.id}: $e');
          debugPrintStack(stackTrace: st);
        }
      }
      return out;
    } catch (e, st) {
      debugPrint('Could not load daily logs for $uid: $e');
      debugPrintStack(stackTrace: st);
      return const [];
    }
  }

  /// Persists a single daily carbon score to
  /// `users/{uid}/carbonScores/{periodKey}`.
  Future<void> persistCarbonScore(
    String uid,
    String periodKey, {
    required double totalCarbon,
    required double transportCarbon,
    required double dietCarbon,
    double energyCarbon = 0,
    double flightCarbon = 0,
  }) async {
    try {
      await _fs
          .collection('users')
          .doc(uid)
          .collection('carbonScores')
          .doc(periodKey)
          .set({
        'periodKey': periodKey,
        'totalCarbon': totalCarbon,
        'transportCarbon': transportCarbon,
        'dietCarbon': dietCarbon,
        'energyCarbon': energyCarbon,
        'flightCarbon': flightCarbon,
        'computedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    } catch (e, st) {
      debugPrint('Could not write carbon score $uid/$periodKey: $e');
      debugPrintStack(stackTrace: st);
    }
  }

  Future<fb.AuthCredential?> _requestGoogleCredential() async {
    // Clear any cached Google account so the chooser is always shown.
    // Without this, on a single-account device, Google Play Services
    // auto-selects and the user never sees the account picker.
    try {
      await _googleSignIn.signOut();
    } catch (error, stack) {
      debugPrint('Google signOut before sign-in failed: $error');
      debugPrintStack(stackTrace: stack);
    }
    final googleUser = await _googleSignIn.signIn();
    if (googleUser == null) return null;

    final googleAuth = await googleUser.authentication;
    return fb.GoogleAuthProvider.credential(
      accessToken: googleAuth.accessToken,
      idToken: googleAuth.idToken,
    );
  }

  /// Profile synchronization is intentionally best-effort. Authentication has
  /// already succeeded, and a Firestore outage or rules issue must not leave
  /// the user with a real account while the UI claims creation failed.
  Future<void> _syncUserProfile(
    fb.User user, {
    bool isNewUser = false,
    String? fallbackName,
  }) async {
    final data = <String, Object?>{
      'uid': user.uid,
      'name': user.displayName ?? fallbackName ?? _appState.userName,
      'email': user.email,
      'householdMembers': _appState.householdMembers,
      'lastLoginAt': FieldValue.serverTimestamp(),
    };
    if (isNewUser) {
      data['createdAt'] = FieldValue.serverTimestamp();
    }

    try {
      await _fs
          .collection('users')
          .doc(user.uid)
          .set(data, SetOptions(merge: true));
    } catch (error, stack) {
      debugPrint('Could not synchronize user profile ${user.uid}: $error');
      debugPrintStack(stackTrace: stack);
    }
  }

  String _mapGooglePlatformError(PlatformException error) {
    final detail = '${error.code} ${error.message ?? ''}'.toLowerCase();
    if (detail.contains('api exception: 10') ||
        detail.contains('apiexception: 10') ||
        detail.contains('developer_error')) {
      return 'Google Sign-In is not configured correctly for this app. '
          'Check the Android package name, SHA-1, and OAuth client in Firebase.';
    }
    if (detail.contains('network')) {
      return 'Connection problem. Check your internet and try again.';
    }
    if (detail.contains('cancel')) {
      return 'Google sign-in was cancelled.';
    }
    return 'Google sign-in failed. Please try again.';
  }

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

  @visibleForTesting
  String mapError(fb.FirebaseAuthException error) {
    switch (error.code) {
      case 'user-not-found':
        return 'No account found with that email.';
      case 'wrong-password':
      case 'invalid-credential':
        return 'Incorrect email or password. Try again.';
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
}
