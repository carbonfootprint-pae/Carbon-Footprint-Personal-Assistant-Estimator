import 'package:flutter_test/flutter_test.dart';
import 'package:carbon_tracker/models/user_profile.dart';

void main() {
  group('UserProfile', () {
    final created = DateTime.utc(2026, 6, 12, 10, 0);
    final login = DateTime.utc(2026, 6, 12, 14, 0);

    test('fromMap builds a UserProfile from a Firestore document', () {
      final p = UserProfile.fromMap({
        'uid': 'abc123',
        'name': 'Raza',
        'email': 'raza@example.com',
        'householdMembers': 3,
        'createdAt': created,
        'lastLoginAt': login,
      });
      expect(p.uid, 'abc123');
      expect(p.name, 'Raza');
      expect(p.email, 'raza@example.com');
      expect(p.householdMembers, 3);
      expect(p.createdAt, created);
      expect(p.lastLoginAt, login);
    });

    test('toMap produces a Firestore-friendly map', () {
      final p = UserProfile(
        uid: 'abc123',
        name: 'Raza',
        email: 'raza@example.com',
        householdMembers: 3,
        createdAt: created,
        lastLoginAt: login,
      );
      expect(p.toMap(), {
        'uid': 'abc123',
        'name': 'Raza',
        'email': 'raza@example.com',
        'householdMembers': 3,
        'createdAt': created,
        'lastLoginAt': login,
      });
    });

    test('round-trip: toMap → fromMap yields equal fields', () {
      final p = UserProfile(
        uid: 'x',
        name: 'Friend',
        email: 'x@y.z',
        householdMembers: 1,
        createdAt: created,
        lastLoginAt: login,
      );
      final restored = UserProfile.fromMap(p.toMap());
      expect(restored.uid, p.uid);
      expect(restored.name, p.name);
      expect(restored.email, p.email);
      expect(restored.householdMembers, p.householdMembers);
      expect(restored.createdAt, p.createdAt);
      expect(restored.lastLoginAt, p.lastLoginAt);
    });

    test('householdMembers defaults to 1 when missing from map', () {
      final p = UserProfile.fromMap({
        'uid': 'x',
        'name': 'Friend',
        'email': 'x@y.z',
        'createdAt': created,
        'lastLoginAt': login,
      });
      expect(p.householdMembers, 1);
    });
  });
}
