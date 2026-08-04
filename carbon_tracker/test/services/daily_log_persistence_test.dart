import 'package:flutter_test/flutter_test.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:carbon_tracker/services/auth_service.dart';
import 'package:carbon_tracker/models/app_state.dart';
import 'package:carbon_tracker/models/models.dart';

void main() {
  late FakeFirebaseFirestore fakeFs;
  late AppState appState;
  late AuthService service;

  setUp(() {
    fakeFs = FakeFirebaseFirestore();
    appState = AppState();
    service = AuthService(
      firebaseAuth: MockFirebaseAuth(),
      firestore: fakeFs,
      appState: appState,
    );
  });

  test('persistDailyLog writes to top-level dailyLogs with uid+date id',
      () async {
    final log = DailyLog(
      date: '2026-06-14',
      transportMode: 'Bike',
      transportDistance: 5,
      dietType: 'Low',
      meals: 3,
      completedHabits: ['Used reusable items (bottle, cup, etc.)'],
    );
    await service.persistDailyLog('user-1', log);

    final snap = await fakeFs.collection('dailyLogs').doc('user-1-2026-06-14').get();
    expect(snap.exists, isTrue);
    expect(snap.data()!['uid'], 'user-1');
    expect(snap.data()!['date'], '2026-06-14');
    expect(snap.data()!['transportMode'], 'Bike');
  });

  test('persistDailyLog overwrites same-day entry (no duplicate)',
      () async {
    final log = DailyLog(date: '2026-06-14', transportMode: 'Car', transportDistance: 20);
    await service.persistDailyLog('user-1', log);
    final updated = DailyLog(date: '2026-06-14', transportMode: 'Bus', transportDistance: 8);
    await service.persistDailyLog('user-1', updated);

    final all = await fakeFs.collection('dailyLogs').get();
    expect(all.docs, hasLength(1));
    expect(all.docs.first.data()['transportMode'], 'Bus');
  });

  test('loadDailyLogs returns only docs whose uid matches', () async {
    final sample = {
      'date': '2026-06-14',
      'transportMode': 'Car',
      'transportDistance': 10.0,
      'dietType': 'Low',
      'meals': 3,
      'completedHabits': <String>[],
      'bottlesUsed': 0,
      'packagingUsed': 0,
      'bagsUsed': 0,
      'plasticFreeGoals': <String>[],
    };
    await fakeFs.collection('dailyLogs').doc('a-2026-06-14').set({
      ...sample, 'uid': 'a',
    });
    await fakeFs.collection('dailyLogs').doc('b-2026-06-14').set({
      ...sample, 'uid': 'b', 'transportMode': 'Bike',
    });

    final loaded = await service.loadDailyLogs('a');
    expect(loaded, hasLength(1));
    expect(loaded.first.transportMode, 'Car');
  });

  test('persistCarbonScore writes to users/{uid}/carbonScores/{id}',
      () async {
    await service.persistCarbonScore(
      'user-1', '2026-06-14',
      totalCarbon: 4.5,
      transportCarbon: 2.0,
      dietCarbon: 2.5,
    );
    final snap = await fakeFs
        .collection('users')
        .doc('user-1')
        .collection('carbonScores')
        .doc('2026-06-14')
        .get();
    expect(snap.exists, isTrue);
    expect(snap.data()!['totalCarbon'], 4.5);
  });
}
