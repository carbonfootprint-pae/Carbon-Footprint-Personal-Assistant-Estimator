import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart' as fb;
import 'package:flutter/foundation.dart';
import 'models.dart';

class AppState extends ChangeNotifier {
  AppState({FirebaseFirestore? firestore, String? uid})
      : _fs = firestore,
        _uid = uid;

  String userName = '';
  int householdMembers = 1;
  bool isLoggedIn = false;
  String userEmail = '';

  // ── Auth mirror (populated by AuthGate) ─────────────────────────────
  // Read-only mirrors of Firebase Auth state. They let existing screens
  // that read AppState keep working while auth becomes Firebase-driven.
  fb.User? authUser;
  bool authEmailVerified = false;
  bool hasOnboarded = false; // set true after OnboardingScreen completes

  // ── Persistence (Firestore) ───────────────────────────────────────────
  // When [attachFirestore] has been called and the user is signed in,
  // save/load methods mirror state to Firestore subcollections. The
  // in-memory state is the source of truth for the UI; the network
  // round-trip is best-effort and never blocks the caller.
  FirebaseFirestore? _fs;
  String? _uid;

  List<DailyLog> logs = [];
  /// Mirror of the top-level `dailyLogs` collection. Populated by
  /// [setDailyLogs] when [AuthService.loadUserData] reads the new
  /// schema. The existing [logs] field continues to back the widget
  /// surface; a future sub-project will migrate widget reads.
  List<DailyLog> dailyLogs = [];

  EnergyData energyData = EnergyData();
  List<FlightData> flights = [];

  void setDailyLogs(List<DailyLog> loaded) {
    dailyLogs = loaded;
    notifyListeners();
  }

  // ── Cross-screen signals ────────────────────────────────────────────────

  /// Set by [DailyLogScreen] when it successfully saves. Consumed by
  /// [DashboardScreen] on its next build to show a confirmation
  /// snackbar. Cleared by [consumeJustSavedFlag].
  bool justSavedDailyLog = false;

  void markJustSaved() {
    justSavedDailyLog = true;
    notifyListeners();
  }

  void consumeJustSavedFlag() {
    if (justSavedDailyLog) {
      justSavedDailyLog = false;
      notifyListeners();
    }
  }

  // ── Date helpers ─────────────────────────────────────────────────────────

  static String dateKey(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  String get todayDateStr => dateKey(DateTime.now());

  DailyLog? get todayLog => logForDate(todayDateStr);

  DailyLog? logForDate(String key) {
    try {
      return logs.firstWhere((l) => l.date == key);
    } catch (_) {
      return null;
    }
  }

  // ── Auth ─────────────────────────────────────────────────────────────────

  void setUser(String name, int members) {
    userName = name.isEmpty ? 'Friend' : name;
    householdMembers = members;
    notifyListeners();
  }

  void login(String email) {
    userEmail = email;
    isLoggedIn = true;
    _unlockAchievement('first_steps');
    notifyListeners();
  }

  // ── Data saving ──────────────────────────────────────────────────────────

  void saveDailyLog(DailyLog log) {
    final idx = logs.indexWhere((l) => l.date == log.date);
    if (idx >= 0) {
      logs[idx] = log;
    } else {
      logs.add(log);
    }
    checkAchievements();
    notifyListeners();
    _writeLog(log);
    _writeTopLevelDailyLog(log);
  }

  /// When set by [AuthService], saving a daily log also writes to
  /// the top-level `dailyLogs` collection. The in-memory `logs` list
  /// is updated regardless; the new write is additive and isolated.
  Future<void> Function(String uid, DailyLog log)?
      _topLevelDailyLogWriter;

  void setTopLevelDailyLogWriter(
    Future<void> Function(String uid, DailyLog log) writer,
  ) {
    _topLevelDailyLogWriter = writer;
  }

  void _writeTopLevelDailyLog(DailyLog log) {
    final uid = _uid;
    final writer = _topLevelDailyLogWriter;
    if (uid == null || writer == null) return;
    unawaited(_safeTopLevelDailyLogWrite(writer, uid, log));
  }

  Future<void> _safeTopLevelDailyLogWrite(
    Future<void> Function(String, DailyLog) writer,
    String uid,
    DailyLog log,
  ) async {
    try {
      await writer(uid, log);
    } catch (e, st) {
      debugPrint('Top-level daily log write failed: $e');
      debugPrintStack(stackTrace: st);
    }
  }

  void saveEnergyData(EnergyData data) {
    energyData = data;
    notifyListeners();
    _writeEnergy(data);
  }

  void addFlight(FlightData flight) {
    flights.add(flight);
    notifyListeners();
    _writeFlight(flight);
  }

  // ── Replace setters (used by AuthService.loadUserData) ────────────────

  void replaceLogs(List<DailyLog> newLogs) {
    logs = newLogs;
    checkAchievements();
    notifyListeners();
  }

  void replaceFlights(List<FlightData> newFlights) {
    flights = newFlights;
    notifyListeners();
  }

  void replaceEnergy(EnergyData e) {
    energyData = e;
    notifyListeners();
  }

  // ── Firestore wiring ──────────────────────────────────────────────────

  void attachFirestore(FirebaseFirestore? firestore, String? uid) {
    _fs = firestore;
    _uid = uid;
  }

  /// Updates the uid used for subcollection paths without touching the
  /// Firestore instance. Use this on auth state changes.
  void setUid(String? uid) {
    _uid = uid;
  }

  /// Reads logs/flights/energy from Firestore and pushes them into the
  /// in-memory state. Best-effort: a Firestore outage must not break
  /// sign-in. Each subcollection load is independent and isolated.
  Future<void> loadUserData(String uid) async {
    _uid = uid;
    final fs = _fs;
    if (fs == null) return;

    // Logs
    try {
      final snap = await fs.collection('users').doc(uid).collection('logs').get();
      final loaded = <DailyLog>[];
      for (final doc in snap.docs) {
        final data = doc.data();
        data['date'] ??= doc.id;
        try {
          loaded.add(DailyLog.fromMap(data));
        } catch (e, st) {
          debugPrint('Skipping malformed log ${doc.id}: $e');
          debugPrintStack(stackTrace: st);
        }
      }
      replaceLogs(loaded);
    } catch (e, st) {
      debugPrint('Could not load logs for $uid: $e');
      debugPrintStack(stackTrace: st);
    }

    // Flights
    try {
      final snap = await fs
          .collection('users')
          .doc(uid)
          .collection('flights')
          .orderBy('date', descending: true)
          .get();
      final loaded = <FlightData>[];
      for (final doc in snap.docs) {
        try {
          loaded.add(FlightData.fromMap(doc.data()));
        } catch (e, st) {
          debugPrint('Skipping malformed flight ${doc.id}: $e');
          debugPrintStack(stackTrace: st);
        }
      }
      replaceFlights(loaded);
    } catch (e, st) {
      debugPrint('Could not load flights for $uid: $e');
      debugPrintStack(stackTrace: st);
    }

    // Energy (singleton doc; missing doc is not an error)
    try {
      final doc = await fs.collection('users').doc(uid).collection('energy').doc('main').get();
      if (doc.exists) {
        replaceEnergy(EnergyData.fromMap(doc.data()!));
      }
    } catch (e, st) {
      debugPrint('Could not load energy for $uid: $e');
      debugPrintStack(stackTrace: st);
    }
  }

  void _writeLog(DailyLog log) {
    final fs = _fs;
    final uid = _uid;
    if (fs == null || uid == null) return;
    unawaited(_safeWrite(
      fs.collection('users').doc(uid).collection('logs').doc(log.date).set(log.toMap()),
      'log ${log.date}',
    ));
  }

  void _writeEnergy(EnergyData data) {
    final fs = _fs;
    final uid = _uid;
    if (fs == null || uid == null) return;
    unawaited(_safeWrite(
      fs.collection('users').doc(uid).collection('energy').doc('main').set(data.toMap()),
      'energy',
    ));
  }

  void _writeFlight(FlightData flight) {
    final fs = _fs;
    final uid = _uid;
    if (fs == null || uid == null) return;
    unawaited(_safeWrite(
      fs.collection('users').doc(uid).collection('flights').add(flight.toMap()),
      'flight',
    ));
  }

  Future<void> _safeWrite(Future<Object?> write, String label) async {
    try {
      await write;
    } catch (e, st) {
      debugPrint('Could not write $label: $e');
      debugPrintStack(stackTrace: st);
    }
  }

  // ── Carbon aggregations ──────────────────────────────────────────────────

  /// Total carbon for the current period (week or month) including energy
  double totalCarbonForPeriod(int days) {
    double total = 0;
    final now = DateTime.now();
    for (int i = 0; i < days; i++) {
      final d = now.subtract(Duration(days: i));
      final key = dateKey(d);
      try {
        final log = logs.firstWhere((l) => l.date == key);
        total += log.totalCarbon;
      } catch (_) {}
    }
    // Add energy (spread daily) and flights in period
    total += energyData.carbonPerDay * days;
    for (final f in flights) {
      final fDate = DateTime.tryParse(f.date);
      if (fDate != null) {
        final diff = now.difference(fDate).inDays;
        if (diff >= 0 && diff < days) {
          total += f.carbonKg;
        }
      }
    }
    return total;
  }

  double get weeklyCarbon => totalCarbonForPeriod(7);
  double get monthlyCarbon => totalCarbonForPeriod(30);

  /// Returns the sum of [DailyLog.totalCarbon] for the [days] most
  /// recent days that have a log entry (transport + diet only,
  /// excludes energy and flights). Result is a parallel list to the
  /// returned labels: index 0 is the most recent day, index N-1 is
  /// the oldest of the window.
  List<MapEntry<DateTime, double>> dailyLogTotals(int days) {
    final out = <MapEntry<DateTime, double>>[];
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    for (int i = 0; i < days; i++) {
      final d = today.subtract(Duration(days: i));
      final key = dateKey(d);
      double total = 0;
      for (final l in logs) {
        if (l.date == key) total += l.totalCarbon;
      }
      out.add(MapEntry(d, total));
    }
    return out;
  }

  /// Last 4 ISO weeks (Mon..Sun) of logged carbon. Index 0 is the
  /// most recent completed week, index 3 is the oldest of the
  /// 4-week window.
  List<MapEntry<DateTime, double>> weeklyLogTotals(int weeks) {
    final out = <MapEntry<DateTime, double>>[];
    final now = DateTime.now();
    // Start of this week (Monday).
    final today = DateTime(now.year, now.month, now.day);
    final daysFromMonday = (today.weekday - DateTime.monday) % 7;
    final thisMonday = today.subtract(Duration(days: daysFromMonday));
    for (int w = 0; w < weeks; w++) {
      final weekStart = thisMonday.subtract(Duration(days: 7 * w));
      final weekEnd = weekStart.add(const Duration(days: 7));
      double total = 0;
      for (final l in logs) {
        final d = DateTime.tryParse(l.date);
        if (d == null) continue;
        if (!d.isBefore(weekStart) && d.isBefore(weekEnd)) {
          total += l.totalCarbon;
        }
      }
      out.add(MapEntry(weekStart, total));
    }
    return out;
  }

  /// Last [months] calendar months of logged carbon. Index 0 is the
  /// current month, index N-1 is the oldest.
  List<MapEntry<DateTime, double>> monthlyLogTotals(int months) {
    final out = <MapEntry<DateTime, double>>[];
    final now = DateTime.now();
    for (int m = 0; m < months; m++) {
      // Year/month of the bucket m months back.
      int year = now.year;
      int month = now.month - m;
      while (month <= 0) {
        month += 12;
        year -= 1;
      }
      final firstOfMonth = DateTime(year, month, 1);
      final firstOfNext =
          month == 12 ? DateTime(year + 1, 1, 1) : DateTime(year, month + 1, 1);
      double total = 0;
      for (final l in logs) {
        final d = DateTime.tryParse(l.date);
        if (d == null) continue;
        if (!d.isBefore(firstOfMonth) && d.isBefore(firstOfNext)) {
          total += l.totalCarbon;
        }
      }
      out.add(MapEntry(firstOfMonth, total));
    }
    return out;
  }

  /// Average kg CO2 per logged day (transport + diet only, no energy)
  double get avgPerDay {
    if (logs.isEmpty) return 0;
    final sum = logs.fold(0.0, (acc, l) => acc + l.totalCarbon);
    return sum / logs.length;
  }

  /// Lowest single-day carbon logged
  double get bestDay {
    if (logs.isEmpty) return 0;
    return logs.map((l) => l.totalCarbon).reduce((a, b) => a < b ? a : b);
  }

  // ── Streaks ──────────────────────────────────────────────────────────────

  int get currentStreak {
    int streak = 0;
    final now = DateTime.now();
    for (int i = 0; i < 365; i++) {
      final key = dateKey(now.subtract(Duration(days: i)));
      if (logs.any((l) => l.date == key)) {
        streak++;
      } else {
        break;
      }
    }
    return streak;
  }

  int get plasticFreeStreak {
    int streak = 0;
    final now = DateTime.now();
    for (int i = 0; i < 365; i++) {
      final key = dateKey(now.subtract(Duration(days: i)));
      try {
        final log = logs.firstWhere((l) => l.date == key);
        if (log.plasticGrams == 0) {
          streak++;
        } else {
          break;
        }
      } catch (_) {
        break;
      }
    }
    return streak;
  }

  // ── Habit stats ──────────────────────────────────────────────────────────

  int get totalHabitsThisWeek {
    int total = 0;
    final now = DateTime.now();
    for (int i = 0; i < 7; i++) {
      final key = dateKey(now.subtract(Duration(days: i)));
      try {
        final log = logs.firstWhere((l) => l.date == key);
        total += log.completedHabits.length;
      } catch (_) {}
    }
    return total;
  }

  // ── Carbon breakdown percentages ─────────────────────────────────────────

  double _totalLoggedCarbon() {
    if (logs.isEmpty) return 0;
    return logs.fold(0.0, (acc, l) => acc + l.totalCarbon);
  }

  double get transportPercent {
    final total = _totalLoggedCarbon();
    if (total == 0) return 0;
    final t = logs.fold(0.0, (acc, l) => acc + l.carbonFromTransport);
    return t / total;
  }

  double get dietPercent {
    final total = _totalLoggedCarbon();
    if (total == 0) return 0;
    final d = logs.fold(0.0, (acc, l) => acc + l.carbonFromDiet);
    return d / total;
  }

  double get energyPercent {
    final wc = weeklyCarbon;
    if (wc == 0) return 0;
    return (energyData.carbonPerDay * 7) / wc;
  }

  double get flightsPercent {
    final wc = weeklyCarbon;
    if (wc == 0 || flights.isEmpty) return 0;
    final now = DateTime.now();
    double flightCarbon = 0;
    for (final f in flights) {
      final fd = DateTime.tryParse(f.date);
      if (fd != null && now.difference(fd).inDays < 7) {
        flightCarbon += f.carbonKg;
      }
    }
    return flightCarbon / wc;
  }

  // ── Plastic totals ───────────────────────────────────────────────────────

  int get totalPlasticGrams {
    if (logs.isEmpty) return 0;
    return logs.fold(0, (acc, l) => acc + l.plasticGrams);
  }

  int get totalPlasticAvoided {
    if (logs.isEmpty) return 0;
    return logs.fold(0, (acc, l) => acc + l.plasticAvoided);
  }

  // ── AI Recommendations (dynamic, based on actual data) ───────────────────

  List<Map<String, String>> get aiRecommendations {
    final recs = <Map<String, String>>[];

    // Highest carbon source
    if (logs.isNotEmpty) {
      final avgTransport =
          logs.fold(0.0, (a, l) => a + l.carbonFromTransport) / logs.length;
      final avgDiet =
          logs.fold(0.0, (a, l) => a + l.carbonFromDiet) / logs.length;

      if (avgTransport > avgDiet) {
        recs.add({
          'icon': '🚌',
          'title': 'Switch to public transport',
          'tag': 'CARBON · TRANSPORT',
          'impact': '-${(avgTransport * 0.53).toStringAsFixed(1)}\nkg CO₂',
          'color': 'blue',
        });
      } else {
        recs.add({
          'icon': '🥗',
          'title': 'Try more plant-based meals this week',
          'tag': 'CARBON · DIET',
          'impact': '-${(avgDiet * 0.40).toStringAsFixed(1)}\nkg CO₂',
          'color': 'green',
        });
      }
    }

    if (totalPlasticGrams > 0) {
      recs.add({
        'icon': '🚫',
        'title': 'Build a plastic-free habit streak',
        'tag': 'PLASTIC · PLASTIC',
        'impact': '-${(totalPlasticGrams * 0.3).toStringAsFixed(0)}\ng plastic',
        'color': 'orange',
      });
    }

    if (totalHabitsThisWeek < 3) {
      recs.add({
        'icon': '✅',
        'title': 'Complete daily habit checklist for easy wins',
        'tag': 'CARBON · HABITS',
        'impact': '-8\nkg CO₂',
        'color': 'purple',
      });
    }

    if (energyData.electricityKwh > 0) {
      recs.add({
        'icon': '💡',
        'title': 'Turn off lights and unplug devices when not in use',
        'tag': 'CARBON · ENERGY',
        'impact': '-2\nkg CO₂',
        'color': 'orange',
      });
    }

    if (recs.isEmpty) {
      recs.add({
        'icon': '🌍',
        'title': 'Log your first daily activity to get recommendations',
        'tag': 'CARBON · GENERAL',
        'impact': 'Start\nnow',
        'color': 'green',
      });
    }

    return recs.take(3).toList();
  }

  // ── Achievements ─────────────────────────────────────────────────────────

  /// IDs stay stable so any persisted earned-state survives the
  /// display rename. Only the title/emoji/description change.
  final List<Achievement> achievements = [
    Achievement(
        id: 'first_steps',
        title: 'First Step',
        description: 'Logged first daily activity',
        emoji: '🌱'),
    Achievement(
        id: 'week_streak',
        title: 'Weekly Warrior',
        description: '7 days logging streak',
        emoji: '🔥'),
    Achievement(
        id: 'climate_champ',
        title: 'Carbon Champion',
        description: '30 day streak',
        emoji: '🏆'),
    Achievement(
        id: 'low_carbon',
        title: 'Eco Hero',
        description: 'Maintain low emissions for 14 days',
        emoji: '🌍'),
  ];

  /// Achievements that were just unlocked by the most recent
  /// [checkAchievements] call. Consumed by the UI to show a
  /// "Badge unlocked" snackbar. Cleared by [consumeNewlyUnlocked].
  final List<Achievement> _newlyUnlocked = [];

  /// Returns a copy of achievements that were unlocked during the
  /// last [checkAchievements] run, then clears the list.
  List<Achievement> consumeNewlyUnlocked() {
    if (_newlyUnlocked.isEmpty) return const [];
    final copy = List<Achievement>.from(_newlyUnlocked);
    _newlyUnlocked.clear();
    return copy;
  }

  void _unlockAchievement(String id) {
    final idx = achievements.indexWhere((a) => a.id == id);
    if (idx >= 0 && !achievements[idx].earned) {
      achievements[idx].earned = true;
      achievements[idx].earnedDate = _fmtDate(DateTime.now());
      _newlyUnlocked.add(achievements[idx]);
    }
  }

  /// Recompute the earned-state for every achievement against the
  /// current [logs] and [currentStreak]. New unlocks are pushed
  /// into [_newlyUnlocked] for the UI to surface.
  void checkAchievements() {
    // First daily log ever.
    if (logs.isNotEmpty) {
      _unlockAchievement('first_steps');
    }

    // 7-day streak.
    if (currentStreak >= 7) _unlockAchievement('week_streak');

    // 30-day streak.
    if (currentStreak >= 30) _unlockAchievement('climate_champ');

    // Eco Hero: 14 consecutive days each with totalCarbon < 10 kg.
    if (_lowCarbonRunDays() >= 14) _unlockAchievement('low_carbon');
  }

  /// Returns the length of the current run of consecutive days (in
  /// date order, oldest to newest) where every day's total carbon
  /// is < 10 kg. Days with no log break the run.
  int _lowCarbonRunDays() {
    if (logs.isEmpty) return 0;
    final byDate = <String, double>{};
    for (final l in logs) {
      byDate[l.date] = l.totalCarbon;
    }
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    int run = 0;
    for (int i = 0; i < 365; i++) {
      final d = today.subtract(Duration(days: i));
      final key = '${d.year}-${d.month.toString().padLeft(2, '0')}-'
          '${d.day.toString().padLeft(2, '0')}';
      final v = byDate[key];
      if (v == null) break;
      if (v >= 10) break;
      run++;
    }
    return run;
  }

  /// Called by `AuthGate` whenever `FirebaseAuth.authStateChanges`
  /// emits. Updates the mirror fields and notifies listeners.
  void setAuthMirror(fb.User? user, bool verified) {
    if (identical(authUser, user) && authEmailVerified == verified) {
      return;
    }
    authUser = user;
    authEmailVerified = verified;
    if (user != null) {
      final displayName = user.displayName?.trim();
      if (userName.isEmpty) {
        userName = displayName != null && displayName.isNotEmpty
            ? displayName
            : 'Friend';
      }
      userEmail = user.email ?? userEmail;
      isLoggedIn = true;
    } else {
      isLoggedIn = false;
    }
    notifyListeners();
  }

  /// Called on sign-out. Resets per-session state to defaults.
  void resetForSignOut() {
    userName = '';
    userEmail = '';
    householdMembers = 1;
    isLoggedIn = false;
    authUser = null;
    authEmailVerified = false;
    logs = [];
    flights = [];
    notifyListeners();
  }

  /// Called by OnboardingScreen when the user finishes capturing
  /// their name + household count. Persists for the session so a
  /// returning user who signs out doesn't see Onboarding again.
  void completeOnboarding(String name, int members) {
    setUser(name, members);
    hasOnboarded = true;
    notifyListeners();
  }

  String _fmtDate(DateTime d) =>
      '${d.month.toString().padLeft(2, '0')}/${d.day.toString().padLeft(2, '0')}/${d.year}';
}
