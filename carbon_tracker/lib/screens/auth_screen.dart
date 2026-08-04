import 'package:firebase_auth/firebase_auth.dart' as fb;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/app_state.dart';
import '../services/auth_service.dart';
import '../theme/app_theme.dart';
import '../widgets/animations.dart';
import '../widgets/app_badge.dart';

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
    final user = await auth.signInWithGoogle();
    if (!mounted) return;
    if (user != null) {
      _revealAuthGate();
      return;
    }
    setState(() {
      _googleBusy = false;
      if (auth.lastError != null) _clientError = auth.lastError;
    });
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
    fb.User? user;
    if (_isSignUp) {
      final appState = context.read<AppState>();
      appState.userName = name;
      user = await auth.registerWithEmail(
        name: name,
        email: email,
        password: pass,
      );
    } else {
      user = await auth.signInWithEmail(email, pass);
    }
    if (!mounted) return;
    if (user != null) {
      _revealAuthGate();
      return;
    }
    setState(() {
      _emailBusy = false;
      if (auth.lastError != null) _clientError = auth.lastError;
    });
  }

  void _revealAuthGate() {
    final navigator = Navigator.of(context);
    if (navigator.canPop()) {
      navigator.pop();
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
              const AppBadge(size: 88),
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
                  style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w800,
                      color: AppColors.primaryDark),
                );
              }),
              const SizedBox(height: 4),
              Text(
                _isSignUp ? 'Sign up to start tracking' : 'Log in to continue',
                style:
                    const TextStyle(fontSize: 13, color: AppColors.textMedium),
              ),
              const SizedBox(height: 28),
              FadeInSlide(
                delay: const Duration(milliseconds: 200),
                duration: const Duration(milliseconds: 450),
                child: _Card(
                  child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Google
                    OutlinedButton(
                      onPressed: authBusy ? null : _onGoogle,
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(double.infinity, 48),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12)),
                        side: const BorderSide(color: AppColors.divider),
                      ),
                      child: _googleBusy
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2))
                          : const Text('Continue with Google',
                              style: TextStyle(
                                  fontSize: 15, color: AppColors.textDark)),
                    ),
                    const SizedBox(height: 14),
                    const Row(children: [
                      Expanded(child: Divider()),
                      Padding(
                        padding: EdgeInsets.symmetric(horizontal: 12),
                        child: Text('or',
                            style: TextStyle(
                                color: AppColors.textLight, fontSize: 13)),
                      ),
                      Expanded(child: Divider()),
                    ]),
                    const SizedBox(height: 14),

                    // Toggle
                    Wrap(
                      alignment: WrapAlignment.center,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 4,
                      children: [
                        Text(
                          _isSignUp
                              ? 'New here? Create an account.'
                              : 'Already have an account? Log in.',
                          style: const TextStyle(
                              color: AppColors.textLight, fontSize: 13),
                        ),
                        TextButton(
                          onPressed: authBusy
                              ? null
                              : () => setState(() {
                                    _isSignUp = !_isSignUp;
                                    _clientError = null;
                                  }),
                          child: Text(_isSignUp
                              ? 'Switch to log in'
                              : 'Switch to sign up'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),

                    if (_isSignUp) ...[
                      const Text('Name',
                          style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w500,
                              color: AppColors.textMedium)),
                      const SizedBox(height: 6),
                      TextField(
                        controller: _nameCtrl,
                        decoration:
                            const InputDecoration(hintText: 'Your name'),
                      ),
                      const SizedBox(height: 12),
                    ],

                    const Text('Email',
                        style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                            color: AppColors.textMedium)),
                    const SizedBox(height: 6),
                    TextField(
                      controller: _emailCtrl,
                      keyboardType: TextInputType.emailAddress,
                      decoration:
                          const InputDecoration(hintText: 'your@email.com'),
                    ),
                    const SizedBox(height: 12),

                    const Text('Password',
                        style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                            color: AppColors.textMedium)),
                    const SizedBox(height: 6),
                    TextField(
                      controller: _passCtrl,
                      obscureText: !_showPass,
                      decoration: InputDecoration(
                        hintText: 'At least 6 characters',
                        suffixIcon: GestureDetector(
                          onTap: () => setState(() => _showPass = !_showPass),
                          child: Icon(
                              _showPass
                                  ? Icons.visibility
                                  : Icons.visibility_off,
                              color: AppColors.textLight,
                              size: 20),
                        ),
                      ),
                    ),

                    if (_clientError != null) ...[
                      const SizedBox(height: 10),
                      Text(_clientError!,
                          style:
                              const TextStyle(color: Colors.red, fontSize: 12)),
                    ],

                    const SizedBox(height: 16),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: authBusy ? null : _onSubmit,
                        style: ElevatedButton.styleFrom(
                          minimumSize: const Size(double.infinity, 48),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12)),
                        ),
                        child: _emailBusy
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                    strokeWidth: 2, color: Colors.white))
                            : Text(_isSignUp ? 'Create Account' : 'Log In'),
                      ),
                    ),
                  ],
                ),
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
        boxShadow: [
          BoxShadow(
              color: Colors.black.withValues(alpha: 0.08),
              blurRadius: 16,
              offset: const Offset(0, 4))
        ],
      ),
      padding: const EdgeInsets.all(22),
      child: child,
    );
  }
}
