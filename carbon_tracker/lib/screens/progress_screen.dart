import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/app_state.dart';
import '../models/models.dart';
import '../theme/app_theme.dart';
import '../widgets/animations.dart';
import '../widgets/progress_charts.dart';

class ProgressScreen extends StatelessWidget {
  const ProgressScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Container(
            width: double.infinity,
            color: AppColors.background,
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 14),
            child: Row(
              children: [
                Container(
                  width: 40, height: 40,
                  decoration: BoxDecoration(color: AppColors.blue, borderRadius: BorderRadius.circular(12)),
                  child: const Center(child: Icon(Icons.trending_down, color: Colors.white, size: 22)),
                ),
                const SizedBox(width: 12),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Your Progress', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: AppColors.primaryDark)),
                    Text('Track your journey to lower emissions', style: TextStyle(fontSize: 12, color: AppColors.textMedium)),
                  ],
                ),
              ],
            ),
          ),

          // Stats row 1
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
            child: Row(
              children: [
                _StatCard(
                  emoji: '📅',
                  label: 'Days Logged',
                  value: CountUp(value: s.logs.length.toDouble(), decimals: 0),
                ),
                const SizedBox(width: 10),
                _StatCard(
                  emoji: '📊',
                  label: 'Avg per Day',
                  value: s.logs.isEmpty
                      ? const Text('--')
                      : CountUp(value: s.avgPerDay, decimals: 1),
                  unit: s.logs.isEmpty ? null : 'kg CO₂',
                ),
              ],
            ),
          ),

          // Stats row 2
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
            child: Row(
              children: [
                _StatCard(
                  emoji: '🏆',
                  label: 'Best Day',
                  value: s.logs.isEmpty
                      ? const Text('--')
                      : CountUp(value: s.bestDay, decimals: 1),
                  unit: s.logs.isEmpty ? null : 'kg CO₂',
                ),
                const SizedBox(width: 10),
                // Streak card - orange gradient
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFFFFB74D), Color(0xFFFF9800)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [BoxShadow(color: Colors.orange.withValues(alpha: 0.3), blurRadius: 8)],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(children: [
                          const Text('🔥', style: TextStyle(fontSize: 16)),
                          const SizedBox(width: 4),
                          Text('Current Streak', style: TextStyle(fontSize: 12, color: Colors.white.withValues(alpha: 0.9))),
                        ]),
                        const SizedBox(height: 6),
                        CountUp(
                          value: s.currentStreak.toDouble(),
                          decimals: 0,
                          style: const TextStyle(fontSize: 32, fontWeight: FontWeight.w800, color: Colors.white, height: 1),
                        ),
                        Text('days in a row', style: TextStyle(fontSize: 11, color: Colors.white.withValues(alpha: 0.8))),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Progress Charts (daily / weekly / monthly)
          _card(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Progress Charts',
                    style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: AppColors.primaryDark)),
                const SizedBox(height: 4),
                Text(
                  'Daily log totals — kg CO₂',
                  style: TextStyle(fontSize: 11, color: AppColors.textLight),
                ),
                const SizedBox(height: 14),
                const ProgressCharts(),
              ],
            ),
          ),

          // Emissions Over Time chart
          _card(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Emissions Over Time', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.primaryDark)),
                const SizedBox(height: 4),
                // Legend
                if (s.logs.isNotEmpty)
                  Wrap(
                    spacing: 12,
                    children: [
                      _LegendDot(color: AppColors.primary, label: 'Total'),
                      _LegendDot(color: AppColors.blue, label: 'Transport'),
                      _LegendDot(color: AppColors.orange, label: 'Diet'),
                    ],
                  ),
                const SizedBox(height: 14),
                s.logs.isEmpty
                    ? SizedBox(
                        height: 160,
                        child: Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Text('📈', style: TextStyle(fontSize: 36)),
                              const SizedBox(height: 8),
                              Text('No data yet — log your first day!', style: TextStyle(color: AppColors.textLight, fontSize: 13)),
                            ],
                          ),
                        ),
                      )
                    : _EmissionsChart(logs: s.logs),
              ],
            ),
          ),

          // Weekly summary (only if data)
          if (s.logs.isNotEmpty)
            _card(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(children: [
                    const Text('📋', style: TextStyle(fontSize: 18)),
                    const SizedBox(width: 8),
                    Text('Summary', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.primaryDark)),
                  ]),
                  const SizedBox(height: 14),
                  _SummaryRow(
                    'Total Carbon (all time)',
                    CountUp(
                      value: s.logs.fold(0.0, (a, l) => a + l.totalCarbon),
                      decimals: 2,
                      suffix: ' kg CO₂',
                    ),
                  ),
                  _SummaryRow('Total Plastic Used', Text('${s.totalPlasticGrams} g')),
                  _SummaryRow('Total Plastic Avoided', Text('${s.totalPlasticAvoided} g')),
                  _SummaryRow('Eco habits completed', Text('${s.totalHabitsThisWeek} (this week)')),
                  _SummaryRow(
                    'Energy CO₂ (daily)',
                    CountUp(
                      value: s.energyData.carbonPerDay,
                      decimals: 3,
                      suffix: ' kg/day',
                    ),
                  ),
                  if (s.flights.isNotEmpty)
                    _SummaryRow(
                      'Total Flight CO₂',
                      CountUp(
                        value: s.flights.fold(0.0, (a, f) => a + f.carbonKg),
                        decimals: 1,
                        suffix: ' kg',
                      ),
                    ),
                ],
              ),
            ),

          // Achievements
          _card(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [
                  const Text('🏆', style: TextStyle(fontSize: 18)),
                  const SizedBox(width: 8),
                  Text('Achievements', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.primaryDark)),
                  const Spacer(),
                  Text('${s.achievements.where((a) => a.earned).length}/${s.achievements.length}',
                      style: TextStyle(fontSize: 13, color: AppColors.textLight, fontWeight: FontWeight.w600)),
                ]),
                const SizedBox(height: 12),
                ...s.achievements.map((a) => _AchievementTile(a)),
              ],
            ),
          ),

          const SizedBox(height: 32),
        ],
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

class _StatCard extends StatelessWidget {
  final String emoji, label;
  final Widget value;
  final String? unit;
  const _StatCard({required this.emoji, required this.label, required this.value, this.unit});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.06), blurRadius: 8)],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              Text(emoji, style: const TextStyle(fontSize: 16)),
              const SizedBox(width: 4),
              Expanded(child: Text(label, style: TextStyle(fontSize: 12, color: AppColors.textMedium), overflow: TextOverflow.ellipsis)),
            ]),
            const SizedBox(height: 6),
            DefaultTextStyle.merge(
              style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w800, color: AppColors.primaryDark, height: 1),
              child: value,
            ),
            if (unit != null)
              Text(unit!, style: TextStyle(fontSize: 11, color: AppColors.textLight)),
          ],
        ),
      ),
    );
  }
}

class _LegendDot extends StatelessWidget {
  final Color color;
  final String label;
  const _LegendDot({required this.color, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(width: 10, height: 10, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
        const SizedBox(width: 4),
        Text(label, style: TextStyle(fontSize: 11, color: AppColors.textMedium)),
      ],
    );
  }
}

class _SummaryRow extends StatelessWidget {
  final String label;
  final Widget value;
  const _SummaryRow(this.label, this.value);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: TextStyle(fontSize: 13, color: AppColors.textMedium)),
          DefaultTextStyle.merge(
            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.primaryDark),
            child: value,
          ),
        ],
      ),
    );
  }
}

class _AchievementTile extends StatelessWidget {
  final Achievement a;
  const _AchievementTile(this.a);

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: a.earned ? const Color(0xFFFFFDE7) : AppColors.background,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: a.earned ? const Color(0xFFF9A825) : AppColors.divider,
          width: a.earned ? 1.5 : 1,
        ),
      ),
      child: Row(
        children: [
          Text(a.emoji,
              style: TextStyle(fontSize: 28, color: a.earned ? null : const Color(0xFFAAAAAA))),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(a.title, style: TextStyle(
                  fontSize: 14, fontWeight: FontWeight.w700,
                  color: a.earned ? AppColors.yellowDark : AppColors.textLight,
                )),
                Text(a.description, style: TextStyle(fontSize: 12, color: a.earned ? AppColors.textMedium : AppColors.textLight)),
                if (a.earned && a.earnedDate != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 3),
                    child: Text('✓ Earned ${a.earnedDate}',
                        style: TextStyle(fontSize: 11, color: AppColors.yellowDark, fontWeight: FontWeight.w600)),
                  ),
              ],
            ),
          ),
          if (a.earned)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(color: AppColors.yellowDark, borderRadius: BorderRadius.circular(8)),
              child: const Text('✓', style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w700)),
            )
          else
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(color: AppColors.divider, borderRadius: BorderRadius.circular(8)),
              child: Text('Locked', style: TextStyle(color: AppColors.textLight, fontSize: 10)),
            ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Custom chart — no external lib needed
// ─────────────────────────────────────────────────────────────────────────────

class _EmissionsChart extends StatelessWidget {
  final List<DailyLog> logs;
  const _EmissionsChart({required this.logs});

  @override
  Widget build(BuildContext context) {
    // Show at most last 14 entries
    final shown = logs.length > 14 ? logs.sublist(logs.length - 14) : logs;
    final maxCarbon = shown.map((l) => l.totalCarbon).reduce((a, b) => a > b ? a : b);
    final safeMax = maxCarbon == 0 ? 1.0 : maxCarbon;

    return Column(
      children: [
        SizedBox(
          height: 180,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Y-axis
              SizedBox(
                width: 36,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(safeMax.toStringAsFixed(0), style: TextStyle(fontSize: 10, color: AppColors.textLight)),
                    Text((safeMax * 0.75).toStringAsFixed(0), style: TextStyle(fontSize: 10, color: AppColors.textLight)),
                    Text((safeMax * 0.5).toStringAsFixed(0), style: TextStyle(fontSize: 10, color: AppColors.textLight)),
                    Text((safeMax * 0.25).toStringAsFixed(0), style: TextStyle(fontSize: 10, color: AppColors.textLight)),
                    Text('0', style: TextStyle(fontSize: 10, color: AppColors.textLight)),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: CustomPaint(
                  painter: _ChartPainter(logs: shown, maxCarbon: safeMax),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 6),
        // X-axis labels
        Padding(
          padding: const EdgeInsets.only(left: 42),
          child: Row(
            children: shown.map((l) {
              final parts = l.date.split('-');
              final month = int.tryParse(parts[1]) ?? 1;
              final day = int.tryParse(parts[2]) ?? 1;
              const months = ['', 'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
              return Expanded(
                child: Text(
                  shown.length <= 7 ? '${months[month]} $day' : '$day',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 9, color: AppColors.textLight),
                ),
              );
            }).toList(),
          ),
        ),
      ],
    );
  }
}

class _ChartPainter extends CustomPainter {
  final List<DailyLog> logs;
  final double maxCarbon;

  _ChartPainter({required this.logs, required this.maxCarbon});

  Offset _pt(int i, double val, Size size) {
    final x = logs.length == 1
        ? size.width / 2
        : size.width * i / (logs.length - 1);
    final y = size.height * (1 - (val / maxCarbon).clamp(0.0, 1.0));
    return Offset(x, y);
  }

  @override
  void paint(Canvas canvas, Size size) {
    if (logs.isEmpty) return;

    // Grid lines
    final grid = Paint()
      ..color = const Color(0xFFEEEEEE)
      ..strokeWidth = 1
      ..style = PaintingStyle.stroke;
    for (int i = 0; i <= 4; i++) {
      final y = size.height * i / 4;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), grid);
    }

    // --- Total line (green) ---
    final totalPts = [for (int i = 0; i < logs.length; i++) _pt(i, logs[i].totalCarbon, size)];
    _drawLine(canvas, totalPts, AppColors.primary, 2.5);
    _fillArea(canvas, totalPts, AppColors.primary.withValues(alpha: 0.08), size);
    for (final p in totalPts) {
      _dot(canvas, p, AppColors.primary, 5);
    }

    // --- Transport line (blue) ---
    final transPts = [for (int i = 0; i < logs.length; i++) _pt(i, logs[i].carbonFromTransport, size)];
    _drawLine(canvas, transPts, AppColors.blue, 1.5);
    for (final p in transPts) {
      _dot(canvas, p, AppColors.blue, 3.5);
    }

    // --- Diet line (orange) ---
    final dietPts = [for (int i = 0; i < logs.length; i++) _pt(i, logs[i].carbonFromDiet, size)];
    _drawLine(canvas, dietPts, AppColors.orange, 1.5);
    for (final p in dietPts) {
      _dot(canvas, p, AppColors.orange, 3.5);
    }
  }

  void _drawLine(Canvas canvas, List<Offset> pts, Color color, double width) {
    if (pts.length < 2) return;
    final paint = Paint()..color = color..strokeWidth = width..style = PaintingStyle.stroke..strokeCap = StrokeCap.round..strokeJoin = StrokeJoin.round;
    final path = Path()..moveTo(pts[0].dx, pts[0].dy);
    for (int i = 1; i < pts.length; i++) {
      path.lineTo(pts[i].dx, pts[i].dy);
    }
    canvas.drawPath(path, paint);
  }

  void _fillArea(Canvas canvas, List<Offset> pts, Color color, Size size) {
    if (pts.length < 2) return;
    final path = Path()..moveTo(pts[0].dx, size.height);
    for (final p in pts) path.lineTo(p.dx, p.dy);
    path.lineTo(pts.last.dx, size.height);
    path.close();
    canvas.drawPath(path, Paint()..color = color..style = PaintingStyle.fill);
  }

  void _dot(Canvas canvas, Offset p, Color color, double r) {
    canvas.drawCircle(p, r, Paint()..color = color..style = PaintingStyle.fill);
    canvas.drawCircle(p, r, Paint()..color = Colors.white..style = PaintingStyle.stroke..strokeWidth = 1.5);
  }

  @override
  bool shouldRepaint(_ChartPainter old) => old.logs != logs || old.maxCarbon != maxCarbon;
}
