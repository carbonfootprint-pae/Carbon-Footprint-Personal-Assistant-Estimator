import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/app_logo.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _nameCtrl = TextEditingController();
  int _members = 1;

  @override
  void dispose() {
    _nameCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
          child: Column(
            children: [
              const SizedBox(height: 12),
              _globeIcon(),
              const SizedBox(height: 20),
              Text(
                'Carbon Footprint Personal\nAssistant Estimator',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w800,
                  color: AppColors.primaryDark,
                  height: 1.3,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                'Track your environmental impact and get personalized recommendations',
                textAlign: TextAlign.center,
                style: TextStyle(
                    fontSize: 13, color: AppColors.textMedium, height: 1.5),
              ),
              const SizedBox(height: 28),
              _whiteCard(
                child: Column(
                  children: [
                    _stepIndicator(currentStep: 1),
                    const SizedBox(height: 6),
                    Text('Step 1 of 3',
                        style: TextStyle(
                            fontSize: 12, color: AppColors.textLight)),
                    const SizedBox(height: 22),

                    // Name
                    _fieldLabel("What's your name?"),
                    const SizedBox(height: 8),
                    TextField(
                      controller: _nameCtrl,
                      textCapitalization: TextCapitalization.words,
                      decoration:
                          const InputDecoration(hintText: 'Enter your name'),
                    ),
                    const SizedBox(height: 22),

                    // Household counter
                    Row(
                      children: [
                        const Icon(Icons.people_outline,
                            color: AppColors.textMedium, size: 18),
                        const SizedBox(width: 6),
                        Text('Household Members',
                            style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: AppColors.textMedium)),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text('Include everyone living in your home',
                        style: TextStyle(
                            fontSize: 12, color: AppColors.textLight)),
                    const SizedBox(height: 12),
                    Container(
                      decoration: BoxDecoration(
                        color: AppColors.primaryLight,
                        borderRadius: BorderRadius.circular(14),
                        border:
                            Border.all(color: AppColors.primaryMid, width: 1.5),
                      ),
                      padding: const EdgeInsets.symmetric(
                          vertical: 16, horizontal: 20),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          _counterBtn(Icons.remove, () {
                            if (_members > 1) setState(() => _members--);
                          }),
                          Column(
                            children: [
                              Text('$_members',
                                  style: TextStyle(
                                      fontSize: 38,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.textDark,
                                      height: 1)),
                              Text(_members == 1 ? 'person' : 'persons',
                                  style: TextStyle(
                                      color: AppColors.textLight,
                                      fontSize: 13)),
                            ],
                          ),
                          _counterBtn(Icons.add, () {
                            if (_members < 17) setState(() => _members++);
                          }),
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text('Select between 1 and 17 members',
                        style: TextStyle(
                            fontSize: 12, color: AppColors.textLight)),
                    const SizedBox(height: 22),

                    // Continue
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: _continue,
                        child: const Text('Continue →'),
                      ),
                    ),
                    const SizedBox(height: 16),
                    const Divider(),
                    const SizedBox(height: 10),
                    _privacyNote(),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _continue() {
    context
        .read<AppState>()
        .completeOnboarding(_nameCtrl.text.trim(), _members);
  }

  Widget _globeIcon() {
    return Container(
      width: 72,
      height: 72,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: Colors.black, width: 3),
        gradient: const LinearGradient(
          colors: [Color(0xFF1976D2), Color(0xFF43A047)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: const Center(
        child: AppLogo(state: LogoState.breathing, size: 48, tint: Colors.white),
      ),
    );
  }

  Widget _whiteCard({required Widget child}) {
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

  Widget _fieldLabel(String text) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Text(text,
          style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w500,
              color: AppColors.textMedium)),
    );
  }

  Widget _counterBtn(IconData icon, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(10),
          boxShadow: [
            BoxShadow(
                color: Colors.black.withValues(alpha: 0.08), blurRadius: 4)
          ],
        ),
        child: Icon(icon, color: AppColors.textMedium, size: 20),
      ),
    );
  }

  Widget _stepIndicator({required int currentStep}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        for (int i = 1; i <= 3; i++) ...[
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color:
                  i <= currentStep ? AppColors.primary : AppColors.primaryLight,
              border: Border.all(
                  color: i <= currentStep
                      ? AppColors.primary
                      : AppColors.primaryMid,
                  width: 1.5),
            ),
            child: Center(
              child: i < currentStep
                  ? const Icon(Icons.check, color: Colors.white, size: 16)
                  : Text('$i',
                      style: TextStyle(
                          color: i == currentStep
                              ? Colors.white
                              : AppColors.primary,
                          fontWeight: FontWeight.w700,
                          fontSize: 13)),
            ),
          ),
          if (i < 3)
            Container(
              width: 44,
              height: 2,
              color: i < currentStep ? AppColors.primary : AppColors.primaryMid,
            ),
        ],
      ],
    );
  }

  Widget _privacyNote() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        const Icon(Icons.lock_outline, size: 14, color: AppColors.textLight),
        const SizedBox(width: 6),
        Text('Your data stays private and secure',
            style: TextStyle(fontSize: 12, color: AppColors.textLight)),
      ],
    );
  }
}
