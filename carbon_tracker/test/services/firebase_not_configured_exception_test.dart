import 'package:flutter_test/flutter_test.dart';
import 'package:carbon_tracker/services/firebase_not_configured_exception.dart';

void main() {
  test('carries the standard message and a cause', () {
    final original = StateError('Default app not initialized');
    final e = FirebaseNotConfiguredException(cause: original);
    expect(e.cause, same(original));
    expect(e.message, contains('Firebase is not configured'));
    expect(e.toString(), contains(original.toString()));
  });
}
