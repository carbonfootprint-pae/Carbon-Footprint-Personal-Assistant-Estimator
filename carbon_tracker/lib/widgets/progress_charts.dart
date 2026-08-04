import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/app_state.dart';
import '../theme/app_theme.dart';

/// Three dynamic charts driven by [AppState.logs]:
///   - Daily: line chart of total carbon for the last 7 days.
///   - Weekly: bar chart of total carbon per week for the last 4 weeks.
///   - Monthly: area chart (filled LineChart) of total carbon per
///     month for the last 12 months.
class ProgressCharts extends StatelessWidget {
  const ProgressCharts({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final daily = state.dailyLogTotals(7);
    final weekly = state.weeklyLogTotals(4);
    final monthly = state.monthlyLogTotals(12);

    final hasAnyData =
        daily.any((e) => e.value > 0) ||
            weekly.any((e) => e.value > 0) ||
            monthly.any((e) => e.value > 0);

    if (!hasAnyData) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 24),
        child: Center(
          child: Text(
            'No data yet — log your first day to see charts.',
            style: TextStyle(color: AppColors.textLight, fontSize: 13),
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _ChartSection(
          icon: '📈',
          title: 'Daily emissions',
          period: 'Last 7 days',
          accent: AppColors.primary,
          entries: _flatten(daily),
          average: _average(daily),
          chart: _DailyLineChart(data: daily),
        ),
        const SizedBox(height: 20),
        _ChartSection(
          icon: '📊',
          title: 'Weekly emissions',
          period: 'Last 4 weeks',
          accent: AppColors.blue,
          entries: _flatten(weekly),
          average: _average(weekly),
          chart: _WeeklyBarChart(data: weekly),
        ),
        const SizedBox(height: 20),
        _ChartSection(
          icon: '🗓️',
          title: 'Monthly emissions',
          period: 'Last 12 months',
          accent: AppColors.primaryDark,
          entries: _flatten(monthly),
          average: _average(monthly),
          chart: _MonthlyAreaChart(data: monthly),
        ),
      ],
    );
  }
}

double _average(List<MapEntry<DateTime, double>> entries) {
  if (entries.isEmpty) return 0;
  final sum = entries.fold(0.0, (a, e) => a + e.value);
  return sum / entries.length;
}

List<MapEntry<DateTime, double>> _flatten(
    List<MapEntry<DateTime, double>> entries) {
  return entries;
}

/// A single chart section, designed for non-technical users:
///   - Big number (the average over the period) with a plain-English unit
///   - Trend pill: up / down / flat compared to the previous period
///   - Period label ("Last 7 days") in plain English
///   - The chart itself, simpler (fewer axis labels, brighter colors)
class _ChartSection extends StatelessWidget {
  final String icon;
  final String title;
  final String period;
  final Color accent;
  final List<MapEntry<DateTime, double>> entries;
  final double average;
  final Widget chart;

  const _ChartSection({
    required this.icon,
    required this.title,
    required this.period,
    required this.accent,
    required this.entries,
    required this.average,
    required this.chart,
  });

  /// Compare the most recent half of [entries] to the older half to
  /// decide up / down / flat. Returns a (label, icon) pair.
  ({String label, String icon, Color color}) _trend() {
    if (entries.length < 2) {
      return (label: 'Just started', icon: '🌱', color: AppColors.textLight);
    }
    final half = entries.length ~/ 2;
    final recent = entries.take(half).fold(0.0, (a, e) => a + e.value) /
        (half == 0 ? 1 : half);
    final older = entries.skip(half).fold(0.0, (a, e) => a + e.value) /
        (entries.length - half == 0 ? 1 : entries.length - half);
    if (older == 0) {
      if (recent == 0) {
        return (
          label: 'No change',
          icon: '➖',
          color: AppColors.textMedium
        );
      }
      return (
        label: 'New activity',
        icon: '✨',
        color: AppColors.primary
      );
    }
    final pct = (recent - older) / older;
    if (pct > 0.05) {
      return (
        label: 'Going up',
        icon: '📈',
        color: AppColors.orange
      );
    } else if (pct < -0.05) {
      return (
        label: 'Going down',
        icon: '🌿',
        color: AppColors.primary
      );
    } else {
      return (
        label: 'Steady',
        icon: '➖',
        color: AppColors.textMedium
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final trend = _trend();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Header row: emoji + title (left) + period pill (right).
        Row(
          children: [
            Text(icon, style: const TextStyle(fontSize: 20)),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                title,
                style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: AppColors.primaryDark),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(width: 8),
            Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: AppColors.primaryLight,
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                period,
                style: const TextStyle(
                    fontSize: 11,
                    color: AppColors.primaryDark,
                    fontWeight: FontWeight.w500),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        // Big number + trend pill: the headline of the section.
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: accent.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    'Average',
                    style: TextStyle(
                        fontSize: 11,
                        color: AppColors.textMedium,
                        fontWeight: FontWeight.w500),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${average.toStringAsFixed(1)} kg CO₂',
                    style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        color: accent),
                  ),
                ],
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: trend.color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(trend.icon,
                        style: const TextStyle(fontSize: 14)),
                    const SizedBox(width: 4),
                    Text(
                      trend.label,
                      style: TextStyle(
                          fontSize: 12,
                          color: trend.color,
                          fontWeight: FontWeight.w700),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        SizedBox(height: 180, child: chart),
      ],
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Daily Line Chart (last 7 days)
// ─────────────────────────────────────────────────────────────────────────────

class _DailyLineChart extends StatelessWidget {
  final List<MapEntry<DateTime, double>> data;
  const _DailyLineChart({required this.data});

  @override
  Widget build(BuildContext context) {
    final spots = <FlSpot>[];
    for (var i = 0; i < data.length; i++) {
      spots.add(FlSpot(i.toDouble(), data[i].value));
    }
    final maxY = _niceMax(spots.map((s) => s.y).fold(0.0, (a, b) => a > b ? a : b));
    final dayLabels = data
        .map((e) => _weekdayShort(e.key.weekday))
        .toList();
    return LineChart(
      LineChartData(
        minX: 0,
        maxX: (data.length - 1).toDouble(),
        minY: 0,
        maxY: maxY,
        gridData: FlGridData(
          show: true,
          drawVerticalLine: false,
          horizontalInterval: maxY / 2,
          getDrawingHorizontalLine: (_) => const FlLine(
            color: Color(0xFFEEEEEE),
            strokeWidth: 1,
          ),
        ),
        titlesData: FlTitlesData(
          rightTitles:
              const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          topTitles:
              const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 32,
              interval: maxY,
              getTitlesWidget: (v, _) => Padding(
                padding: const EdgeInsets.only(right: 4),
                child: Text(
                  v.toStringAsFixed(0),
                  style: const TextStyle(
                      fontSize: 10, color: AppColors.textLight),
                ),
              ),
            ),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 22,
              interval: 1,
              getTitlesWidget: (v, _) {
                final i = v.toInt();
                if (i < 0 || i >= dayLabels.length) {
                  return const SizedBox.shrink();
                }
                // Only label the first and last day so the X axis
                // is readable on a phone screen.
                if (i != 0 && i != dayLabels.length - 1) {
                  return const SizedBox.shrink();
                }
                return Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(
                    i == 0 ? 'Today' : dayLabels[i],
                    style: const TextStyle(
                        fontSize: 10, color: AppColors.textLight),
                  ),
                );
              },
            ),
          ),
        ),
        borderData: FlBorderData(show: false),
        lineTouchData: LineTouchData(
          touchTooltipData: LineTouchTooltipData(
            getTooltipItems: (touched) => touched
                .map((t) => LineTooltipItem(
                      '${t.y.toStringAsFixed(2)} kg',
                      const TextStyle(
                          color: Colors.white,
                          fontSize: 11,
                          fontWeight: FontWeight.w600),
                    ))
                .toList(),
          ),
        ),
        lineBarsData: [
          LineChartBarData(
            spots: spots,
            isCurved: true,
            curveSmoothness: 0.25,
            color: AppColors.primary,
            barWidth: 2.5,
            isStrokeCapRound: true,
            dotData: FlDotData(
              show: true,
              getDotPainter: (spot, _, __, ___) => FlDotCirclePainter(
                radius: 3.5,
                color: AppColors.primary,
                strokeWidth: 1.5,
                strokeColor: Colors.white,
              ),
            ),
            belowBarData: BarAreaData(
              show: true,
              color: AppColors.primary.withValues(alpha: 0.12),
            ),
          ),
        ],
      ),
    );
  }

  String _weekdayShort(int weekday) {
    // DateTime.monday = 1, sunday = 7.
    const labels = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    return labels[(weekday - 1).clamp(0, 6)];
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Weekly Bar Chart (last 4 weeks)
// ─────────────────────────────────────────────────────────────────────────────

class _WeeklyBarChart extends StatelessWidget {
  final List<MapEntry<DateTime, double>> data;
  const _WeeklyBarChart({required this.data});

  @override
  Widget build(BuildContext context) {
    final maxY = _niceMax(
        data.map((e) => e.value).fold(0.0, (a, b) => a > b ? a : b));
    return BarChart(
      BarChartData(
        alignment: BarChartAlignment.spaceAround,
        maxY: maxY,
        minY: 0,
        gridData: FlGridData(
          show: true,
          drawVerticalLine: false,
          horizontalInterval: maxY / 2,
          getDrawingHorizontalLine: (_) => const FlLine(
            color: Color(0xFFEEEEEE),
            strokeWidth: 1,
          ),
        ),
        titlesData: FlTitlesData(
          rightTitles:
              const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          topTitles:
              const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 32,
              interval: maxY,
              getTitlesWidget: (v, _) => Padding(
                padding: const EdgeInsets.only(right: 4),
                child: Text(
                  v.toStringAsFixed(0),
                  style: const TextStyle(
                      fontSize: 10, color: AppColors.textLight),
                ),
              ),
            ),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 24,
              getTitlesWidget: (v, _) {
                final i = v.toInt();
                if (i < 0 || i >= data.length) {
                  return const SizedBox.shrink();
                }
                // Only label the first and last bar.
                if (i != 0 && i != data.length - 1) {
                  return const SizedBox.shrink();
                }
                return Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(
                    i == 0 ? 'This wk' : '4w ago',
                    style: const TextStyle(
                        fontSize: 10, color: AppColors.textLight),
                  ),
                );
              },
            ),
          ),
        ),
        borderData: FlBorderData(show: false),
        barTouchData: BarTouchData(
          touchTooltipData: BarTouchTooltipData(
            getTooltipItem: (group, gIdx, rod, rIdx) {
              return BarTooltipItem(
                '${rod.toY.toStringAsFixed(2)} kg',
                const TextStyle(
                    color: Colors.white,
                    fontSize: 11,
                    fontWeight: FontWeight.w600),
              );
            },
          ),
        ),
        barGroups: [
          for (var i = 0; i < data.length; i++)
            BarChartGroupData(
              x: i,
              barRods: [
                BarChartRodData(
                  toY: data[i].value,
                  color: AppColors.blue,
                  width: 22,
                  borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(6)),
                  backDrawRodData: BackgroundBarChartRodData(
                    show: true,
                    toY: maxY,
                    color: AppColors.blueLight.withValues(alpha: 0.4),
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Monthly Area Chart (last 12 months)
// ─────────────────────────────────────────────────────────────────────────────

class _MonthlyAreaChart extends StatelessWidget {
  final List<MapEntry<DateTime, double>> data;
  const _MonthlyAreaChart({required this.data});

  @override
  Widget build(BuildContext context) {
    final spots = <FlSpot>[];
    for (var i = 0; i < data.length; i++) {
      spots.add(FlSpot(i.toDouble(), data[i].value));
    }
    final maxY = _niceMax(spots.map((s) => s.y).fold(0.0, (a, b) => a > b ? a : b));
    return LineChart(
      LineChartData(
        minX: 0,
        maxX: (data.length - 1).toDouble(),
        minY: 0,
        maxY: maxY,
        gridData: FlGridData(
          show: true,
          drawVerticalLine: false,
          horizontalInterval: maxY / 2,
          getDrawingHorizontalLine: (_) => const FlLine(
            color: Color(0xFFEEEEEE),
            strokeWidth: 1,
          ),
        ),
        titlesData: FlTitlesData(
          rightTitles:
              const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          topTitles:
              const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 32,
              interval: maxY,
              getTitlesWidget: (v, _) => Padding(
                padding: const EdgeInsets.only(right: 4),
                child: Text(
                  v.toStringAsFixed(0),
                  style: const TextStyle(
                      fontSize: 10, color: AppColors.textLight),
                ),
              ),
            ),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 22,
              interval: 1,
              getTitlesWidget: (v, _) {
                final i = v.toInt();
                if (i < 0 || i >= data.length) {
                  return const SizedBox.shrink();
                }
                // Only label the first and last month.
                if (i != 0 && i != data.length - 1) {
                  return const SizedBox.shrink();
                }
                return Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(
                    i == 0 ? 'Now' : '12m ago',
                    style: const TextStyle(
                        fontSize: 10, color: AppColors.textLight),
                  ),
                );
              },
            ),
          ),
        ),
        borderData: FlBorderData(show: false),
        lineTouchData: LineTouchData(
          touchTooltipData: LineTouchTooltipData(
            getTooltipItems: (touched) => touched
                .map((t) => LineTooltipItem(
                      '${t.y.toStringAsFixed(2)} kg',
                      const TextStyle(
                          color: Colors.white,
                          fontSize: 11,
                          fontWeight: FontWeight.w600),
                    ))
                .toList(),
          ),
        ),
        lineBarsData: [
          LineChartBarData(
            spots: spots,
            isCurved: true,
            curveSmoothness: 0.30,
            color: AppColors.primaryDark,
            barWidth: 2.5,
            isStrokeCapRound: true,
            dotData: FlDotData(
              show: true,
              getDotPainter: (spot, _, __, ___) => FlDotCirclePainter(
                radius: 3,
                color: AppColors.primaryDark,
                strokeWidth: 1.5,
                strokeColor: Colors.white,
              ),
            ),
            belowBarData: BarAreaData(
              show: true,
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  AppColors.primary.withValues(alpha: 0.35),
                  AppColors.primary.withValues(alpha: 0.02),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Returns a "nice" upper bound for the Y axis: rounded up to the
/// next multiple of a step, with a small headroom margin. Always
/// returns at least 1 so the chart has visible vertical space.
double _niceMax(double maxValue) {
  if (maxValue <= 0) return 1.0;
  final withHeadroom = maxValue * 1.15;
  // Choose a step that keeps the chart readable.
  double step;
  if (withHeadroom <= 5) {
    step = 1;
  } else if (withHeadroom <= 20) {
    step = 5;
  } else if (withHeadroom <= 50) {
    step = 10;
  } else {
    step = (withHeadroom / 4).ceilToDouble();
  }
  return (withHeadroom / step).ceil() * step;
}
