import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/app_state.dart';
import '../theme/app_theme.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  bool _weekView = true;

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final hasData = s.logs.isNotEmpty;
    final totalCarbon = _weekView ? s.weeklyCarbon : s.monthlyCarbon;

    // Show a confirmation snackbar if the user just saved a daily log
    // and we are now on the Dashboard. Post-frame so the Scaffold
    // messenger is available.
    if (s.justSavedDailyLog) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Daily Log Saved Successfully'),
          backgroundColor: AppColors.primary,
          duration: Duration(seconds: 3),
        ));
        context.read<AppState>().consumeJustSavedFlag();
      });
    }

    // Show "Badge unlocked" snackbars for any achievement that
    // [checkAchievements] marked as newly earned this build.
    final newlyUnlocked = s.consumeNewlyUnlocked();
    if (newlyUnlocked.isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        for (final a in newlyUnlocked) {
          ScaffoldMessenger.of(context)
              .showSnackBar(SnackBar(
                content: Text('${a.emoji} Badge unlocked: ${a.title}'),
                backgroundColor: AppColors.yellowDark,
                duration: const Duration(seconds: 4),
              ))
              .closed
              .then((_) {});
        }
      });
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Container(
            color: AppColors.background,
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Dashboard', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: AppColors.primaryDark)),
                Text('Your carbon & plastic overview', style: TextStyle(fontSize: 13, color: AppColors.textMedium)),
                const SizedBox(height: 12),
                Container(
                  decoration: BoxDecoration(
                    color: AppColors.white,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: AppColors.divider),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _ToggleBtn('Week', _weekView, () => setState(() => _weekView = true)),
                      _ToggleBtn('Month', !_weekView, () => setState(() => _weekView = false)),
                    ],
                  ),
                ),
              ],
            ),
          ),

          if (!hasData) ...[
            _card(child: Column(
              children: [
                const SizedBox(height: 24),
                const Text('📊', style: TextStyle(fontSize: 52)),
                const SizedBox(height: 16),
                Text('No data yet', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: AppColors.primaryDark)),
                const SizedBox(height: 8),
                Text('Start logging your daily activities to\nsee your environmental impact',
                    textAlign: TextAlign.center, style: TextStyle(fontSize: 13, color: AppColors.textLight, height: 1.5)),
                const SizedBox(height: 24),
              ],
            )),
          ] else ...[

            // Carbon footprint card
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(colors: [Color(0xFF66BB6A), Color(0xFF43A047)], begin: Alignment.topLeft, end: Alignment.bottomRight),
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Column(
                  children: [
                    Text('CARBON FOOTPRINT', style: TextStyle(color: Colors.white.withValues(alpha: 0.85), fontSize: 12, letterSpacing: 1.2, fontWeight: FontWeight.w600)),
                    const SizedBox(height: 8),
                    Text(totalCarbon.toStringAsFixed(1), style: const TextStyle(color: Colors.white, fontSize: 52, fontWeight: FontWeight.w800, height: 1)),
                    Text('kg CO₂ (${_weekView ? "this week" : "this month"})', style: TextStyle(color: Colors.white.withValues(alpha: 0.9), fontSize: 14)),
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        _WhiteStat(value: s.avgPerDay.toStringAsFixed(1), label: 'kg per day'),
                        const SizedBox(width: 40),
                        _WhiteStat(value: '${s.logs.length}', label: 'days logged'),
                      ],
                    ),
                  ],
                ),
              ),
            ),

            // Plastic usage card
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(colors: [Color(0xFFFF7043), Color(0xFFFF5722)], begin: Alignment.topLeft, end: Alignment.bottomRight),
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Column(
                  children: [
                    Text('PLASTIC USAGE', style: TextStyle(color: Colors.white.withValues(alpha: 0.85), fontSize: 12, letterSpacing: 1.2, fontWeight: FontWeight.w600)),
                    const SizedBox(height: 8),
                    Text('${s.totalPlasticGrams}', style: const TextStyle(color: Colors.white, fontSize: 52, fontWeight: FontWeight.w800, height: 1)),
                    Text('grams', style: TextStyle(color: Colors.white.withValues(alpha: 0.9), fontSize: 16)),
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                      decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.2), borderRadius: BorderRadius.circular(10)),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Text('🎉', style: TextStyle(fontSize: 14)),
                          const SizedBox(width: 8),
                          Text('Plastic Avoided: ${s.totalPlasticAvoided}g', style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w700)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // Carbon Breakdown
            _card(child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [
                  const Text('📊', style: TextStyle(fontSize: 18)),
                  const SizedBox(width: 8),
                  Text('Carbon Breakdown', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.primaryDark)),
                ]),
                const SizedBox(height: 14),
                Row(
                  children: [
                    _BreakdownTile('🚗', 'Transport', s.transportPercent, (s.transportPercent * s.avgPerDay).toStringAsFixed(1), AppColors.blueLight, AppColors.blue),
                    const SizedBox(width: 10),
                    _BreakdownTile('🏠', 'Energy', s.energyPercent, s.energyData.carbonPerDay.toStringAsFixed(2), AppColors.orangeLight, AppColors.orange),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    _BreakdownTile('🍽️', 'Diet', s.dietPercent, (s.dietPercent * s.avgPerDay).toStringAsFixed(1), AppColors.greenLight, AppColors.primary),
                    const SizedBox(width: 10),
                    _BreakdownTile('✈️', 'Flights', s.flightsPercent, (s.flightsPercent * totalCarbon).toStringAsFixed(1), AppColors.blueLight, AppColors.blue),
                  ],
                ),
              ],
            )),

            // Habits & Streak
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
              child: Row(
                children: [
                  Expanded(child: _StatMiniCard(emoji: '✅', title: 'Habits Completed', value: '${s.totalHabitsThisWeek}', subtitle: 'eco-friendly actions this week')),
                  const SizedBox(width: 12),
                  Expanded(child: _StatMiniCard(emoji: '🔥', title: 'Plastic-Free Streak', value: '${s.plasticFreeStreak}', subtitle: 'consecutive days')),
                ],
              ),
            ),

            // AI Recommendations
            _card(child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [
                  const Text('🤖', style: TextStyle(fontSize: 18)),
                  const SizedBox(width: 8),
                  Text('AI Recommendations', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.primaryDark)),
                ]),
                const SizedBox(height: 12),
                ...s.aiRecommendations.map((r) {
                  final colorMap = {
                    'blue': AppColors.blueLight,
                    'green': AppColors.greenLight,
                    'orange': AppColors.orangeLight,
                    'purple': AppColors.purpleLight,
                  };
                  final iconColorMap = {
                    'blue': AppColors.blue,
                    'green': AppColors.primary,
                    'orange': AppColors.orange,
                    'purple': Colors.purple,
                  };
                  final bg = colorMap[r['color']] ?? AppColors.greenLight;
                  final ic = iconColorMap[r['color']] ?? AppColors.primary;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: _RecommendationCard(
                      icon: r['icon']!,
                      title: r['title']!,
                      tag: r['tag']!,
                      impact: r['impact']!,
                      bg: bg,
                      impactColor: ic,
                    ),
                  );
                }),
              ],
            )),
          ],
          const SizedBox(height: 24),
        ],
      ),
      ),
    );
  }

  Widget _card({required Widget child}) {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.06), blurRadius: 8, offset: const Offset(0, 2))],
      ),
      child: child,
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────

class _ToggleBtn extends StatelessWidget {
  final String label;
  final bool active;
  final VoidCallback onTap;
  const _ToggleBtn(this.label, this.active, this.onTap);

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
        decoration: BoxDecoration(
          color: active ? AppColors.primary : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Text(label, style: TextStyle(color: active ? Colors.white : AppColors.textMedium, fontWeight: active ? FontWeight.w600 : FontWeight.normal, fontSize: 14)),
      ),
    );
  }
}

class _WhiteStat extends StatelessWidget {
  final String value, label;
  const _WhiteStat({required this.value, required this.label});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(value, style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w700)),
        Text(label, style: TextStyle(color: Colors.white.withValues(alpha: 0.8), fontSize: 11)),
      ],
    );
  }
}

class _BreakdownTile extends StatelessWidget {
  final String emoji, label, kg;
  final double percent;
  final Color bg, iconColor;
  const _BreakdownTile(this.emoji, this.label, this.percent, this.kg, this.bg, this.iconColor);

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(14)),
        child: Column(
          children: [
            Container(
              width: 36, height: 36,
              decoration: BoxDecoration(color: iconColor, shape: BoxShape.circle),
              child: Center(child: Text(emoji, style: const TextStyle(fontSize: 16))),
            ),
            const SizedBox(height: 8),
            Text(label, style: TextStyle(fontSize: 12, color: AppColors.textMedium)),
            const SizedBox(height: 4),
            Text('${(percent * 100).toStringAsFixed(0)}%', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: iconColor)),
            Text('$kg kg', style: TextStyle(fontSize: 11, color: AppColors.textMedium)),
          ],
        ),
      ),
    );
  }
}

class _StatMiniCard extends StatelessWidget {
  final String emoji, title, value, subtitle;
  const _StatMiniCard({required this.emoji, required this.title, required this.value, required this.subtitle});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.06), blurRadius: 8)],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Text(emoji, style: const TextStyle(fontSize: 15)),
            const SizedBox(width: 6),
            Expanded(child: Text(title, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.primaryDark))),
          ]),
          const SizedBox(height: 8),
          Text(value, style: TextStyle(fontSize: 28, fontWeight: FontWeight.w800, color: AppColors.primary)),
          Text(subtitle, style: TextStyle(fontSize: 11, color: AppColors.textLight)),
        ],
      ),
    );
  }
}

class _RecommendationCard extends StatelessWidget {
  final String icon, title, tag, impact;
  final Color bg, impactColor;
  const _RecommendationCard({required this.icon, required this.title, required this.tag, required this.impact, required this.bg, required this.impactColor});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(14)),
      child: Row(
        children: [
          Container(
            width: 38, height: 38,
            decoration: const BoxDecoration(shape: BoxShape.circle, color: Colors.white),
            child: Center(child: Text(icon, style: const TextStyle(fontSize: 18))),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.primaryDark)),
                const SizedBox(height: 3),
                Text(tag, style: TextStyle(fontSize: 10, color: AppColors.textLight, letterSpacing: 0.5)),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Container(
            width: 44, height: 44,
            decoration: BoxDecoration(color: impactColor, shape: BoxShape.circle),
            child: Center(
              child: Text(impact, textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.white, fontSize: 9, fontWeight: FontWeight.w700, height: 1.3)),
            ),
          ),
        ],
      ),
    );
  }
}
