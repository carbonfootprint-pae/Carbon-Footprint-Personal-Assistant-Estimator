import 'package:flutter_test/flutter_test.dart';
import 'package:carbon_tracker/models/app_state.dart';
import 'package:carbon_tracker/models/models.dart';

void main() {
  group('AppState chart aggregations', () {
    test('dailyLogTotals(7) returns 7 entries from today backwards', () {
      final state = AppState();
      final out = state.dailyLogTotals(7);
      expect(out, hasLength(7));
      // Index 0 should be today; index 6 should be 6 days ago.
      final now = DateTime.now();
      expect(out.first.key.year, now.year);
      expect(out.first.key.month, now.month);
      expect(out.first.key.day, now.day);
      final expected6 = now.subtract(const Duration(days: 6));
      expect(out.last.key.year, expected6.year);
      expect(out.last.key.month, expected6.month);
      expect(out.last.key.day, expected6.day);
    });

    test('dailyLogTotals sums logs for matching date only', () {
      final state = AppState();
      final today = AppState.dateKey(DateTime.now());
      state.saveDailyLog(DailyLog(
        date: today,
        transportMode: 'Bus',
        transportDistance: 100,
        dietType: 'Low',
        meals: 3,
      ));
      final out = state.dailyLogTotals(7);
      // Bus 100 * 0.089 = 8.9; Low 3 meals * 0.9 = 2.7; total 11.6
      expect(out.first.value, closeTo(11.60, 0.001));
    });

    test('weeklyLogTotals(4) returns 4 weekly buckets', () {
      final state = AppState();
      final out = state.weeklyLogTotals(4);
      expect(out, hasLength(4));
      // Each bucket starts on a Monday.
      for (final e in out) {
        expect(e.key.weekday, DateTime.monday);
      }
    });

    test('weeklyLogTotals includes a log in its week', () {
      final state = AppState();
      // Build a date inside the current week.
      final now = DateTime.now();
      final monday = now.subtract(Duration(
          days: (now.weekday - DateTime.monday) % 7));
      final wednesday = monday.add(const Duration(days: 2));
      state.saveDailyLog(DailyLog(
        date: AppState.dateKey(wednesday),
        transportMode: 'Bus',
        transportDistance: 100,
        dietType: 'Low',
        meals: 3,
      ));
      final out = state.weeklyLogTotals(4);
      // Bus 100 * 0.089 = 8.9; Low 3 meals * 0.9 = 2.7; total 11.6
      expect(out.first.value, closeTo(11.60, 0.001));
    });

    test('monthlyLogTotals(12) returns 12 monthly buckets', () {
      final state = AppState();
      final out = state.monthlyLogTotals(12);
      expect(out, hasLength(12));
      // First bucket is the current month; last is 11 months back.
      final now = DateTime.now();
      expect(out.first.key.year, now.year);
      expect(out.first.key.month, now.month);
    });

    test('monthlyLogTotals sums logs in the current month', () {
      final state = AppState();
      final now = DateTime.now();
      final firstOfMonth = DateTime(now.year, now.month, 5);
      state.saveDailyLog(DailyLog(
        date: AppState.dateKey(firstOfMonth),
        transportMode: 'Bus',
        transportDistance: 100,
        dietType: 'Low',
        meals: 3,
      ));
      final out = state.monthlyLogTotals(12);
      // Bus 100 * 0.089 = 8.9; Low 3 meals * 0.9 = 2.7; total 11.6
      expect(out.first.value, closeTo(11.60, 0.001));
    });

    test('dailyLogTotals(7) is non-empty even with no logs', () {
      final state = AppState();
      final out = state.dailyLogTotals(7);
      expect(out, hasLength(7));
      for (final e in out) {
        expect(e.value, 0.0);
      }
    });

    test('weeklyLogTotals(4) aggregates 7 days into a single bucket', () {
      final state = AppState();
      final now = DateTime.now();
      // Add a log on the Monday of this week.
      final monday = now.subtract(
          Duration(days: (now.weekday - DateTime.monday) % 7));
      state.saveDailyLog(DailyLog(
        date: AppState.dateKey(monday),
        transportMode: 'Bus',
        transportDistance: 10,
        dietType: 'Low',
        meals: 3,
      ));
      final out = state.weeklyLogTotals(4);
      // Bus 10 * 0.089 = 0.89; Low 3 meals * 0.9 = 2.7; total 3.59
      expect(out.first.value, closeTo(3.59, 0.01));
    });
  });
}
