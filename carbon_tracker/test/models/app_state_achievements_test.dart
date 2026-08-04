import 'package:flutter_test/flutter_test.dart';
import 'package:carbon_tracker/models/app_state.dart';
import 'package:carbon_tracker/models/models.dart';

/// Helper: add a daily log on the given [date] with the given total
/// carbon (via bus factor at the supplied distance + Low/3 meals).
/// totalCarbon = distance * 0.089 + 3 * 0.9 (Low diet).
DailyLog _logOn(DateTime date, double distance) {
  return DailyLog(
    date: AppState.dateKey(date),
    transportMode: 'Bus',
    transportDistance: distance,
    dietType: 'Low',
    meals: 3,
  );
}

void main() {
  group('Achievements', () {
    test('checkAchievements awards First Step on first log', () {
      final state = AppState();
      expect(state.achievements.firstWhere((a) => a.id == 'first_steps').earned,
          isFalse);
      state.saveDailyLog(_logOn(DateTime.now(), 10));
      expect(state.achievements.firstWhere((a) => a.id == 'first_steps').earned,
          isTrue);
    });

    test('checkAchievements awards Weekly Warrior at a 7-day streak', () {
      final state = AppState();
      // Seed 7 consecutive days ending today.
      final today = DateTime.now();
      for (int i = 0; i < 7; i++) {
        state.saveDailyLog(_logOn(today.subtract(Duration(days: i)), 10));
      }
      expect(state.currentStreak, 7);
      expect(state.achievements.firstWhere((a) => a.id == 'week_streak').earned,
          isTrue);
    });

    test('checkAchievements does NOT award Weekly Warrior at 6 days', () {
      final state = AppState();
      final today = DateTime.now();
      for (int i = 0; i < 6; i++) {
        state.saveDailyLog(_logOn(today.subtract(Duration(days: i)), 10));
      }
      expect(state.currentStreak, 6);
      expect(state.achievements.firstWhere((a) => a.id == 'week_streak').earned,
          isFalse);
    });

    test('checkAchievements awards Carbon Champion at a 30-day streak', () {
      final state = AppState();
      final today = DateTime.now();
      for (int i = 0; i < 30; i++) {
        state.saveDailyLog(_logOn(today.subtract(Duration(days: i)), 10));
      }
      expect(state.achievements.firstWhere((a) => a.id == 'climate_champ').earned,
          isTrue);
    });

    test('checkAchievements awards Eco Hero at 14 consecutive low-carbon days',
        () {
      final state = AppState();
      final today = DateTime.now();
      // 14 days, each 8.0 kg (below 10 kg threshold).
      for (int i = 0; i < 14; i++) {
        state.saveDailyLog(_logOn(today.subtract(Duration(days: i)), 8));
      }
      expect(state.achievements.firstWhere((a) => a.id == 'low_carbon').earned,
          isTrue);
    });

    test('Eco Hero is NOT awarded when a single high-carbon day breaks the run',
        () {
      final state = AppState();
      final today = DateTime.now();
      // 14 low days, then a 20-kg day.
      for (int i = 1; i <= 14; i++) {
        state.saveDailyLog(_logOn(today.subtract(Duration(days: i)), 8));
      }
      // Today is high carbon: 20 kg.
      state.saveDailyLog(_logOn(today, 200));
      expect(state.achievements.firstWhere((a) => a.id == 'low_carbon').earned,
          isFalse);
    });

    test('achievement entries match the documented spec', () {
      final state = AppState();
      final byId = {for (final a in state.achievements) a.id: a};
      expect(byId.keys, containsAll(['first_steps', 'week_streak',
        'climate_champ', 'low_carbon']));
      expect(byId['first_steps']!.title, 'First Step');
      expect(byId['first_steps']!.emoji, '🌱');
      expect(byId['week_streak']!.title, 'Weekly Warrior');
      expect(byId['week_streak']!.emoji, '🔥');
      expect(byId['climate_champ']!.title, 'Carbon Champion');
      expect(byId['climate_champ']!.emoji, '🏆');
      expect(byId['low_carbon']!.title, 'Eco Hero');
      expect(byId['low_carbon']!.emoji, '🌍');
    });

    test('newlyUnlocked queue is populated and consumable', () {
      final state = AppState();
      state.saveDailyLog(_logOn(DateTime.now(), 10));
      final unlocked = state.consumeNewlyUnlocked();
      expect(unlocked.any((a) => a.id == 'first_steps'), isTrue);
      // Second call returns nothing.
      expect(state.consumeNewlyUnlocked(), isEmpty);
    });
  });
}
