/// Typed representation of a `users/{uid}` Firestore document.
///
/// All times are stored as `DateTime` in UTC; the conversion to/from
/// Firestore `Timestamp` happens at the Firestore layer in `AuthService`.
class UserProfile {
  final String uid;
  final String name;
  final String email;
  final int householdMembers;
  final DateTime createdAt;
  final DateTime lastLoginAt;

  const UserProfile({
    required this.uid,
    required this.name,
    required this.email,
    required this.householdMembers,
    required this.createdAt,
    required this.lastLoginAt,
  });

  Map<String, dynamic> toMap() => {
        'uid': uid,
        'name': name,
        'email': email,
        'householdMembers': householdMembers,
        'createdAt': createdAt,
        'lastLoginAt': lastLoginAt,
      };

  factory UserProfile.fromMap(Map<String, dynamic> m) => UserProfile(
        uid: m['uid'] as String,
        name: m['name'] as String,
        email: m['email'] as String,
        householdMembers: (m['householdMembers'] as num?)?.toInt() ?? 1,
        createdAt: m['createdAt'] as DateTime,
        lastLoginAt: m['lastLoginAt'] as DateTime,
      );
}
