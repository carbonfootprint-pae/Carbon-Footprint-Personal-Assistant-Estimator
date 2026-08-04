import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/app_state.dart';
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
    final appState = context.read<AppState>();
    await auth.signOut();
    if (mounted) {
      appState.resetForSignOut();
    }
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
