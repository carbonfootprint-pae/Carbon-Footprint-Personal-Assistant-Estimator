import 'package:flutter_test/flutter_test.dart';
import 'package:carbon_tracker/models/app_state.dart';
import 'package:carbon_tracker/models/models.dart';
import 'package:carbon_tracker/services/chat_service.dart';
import 'package:carbon_tracker/models/chat_message.dart';

ChatMessage _userMessage(String text) => ChatMessage(
      id: 'm1',
      uid: 'u1',
      text: text,
      fromBot: false,
      createdAt: DateTime(2026, 6, 15),
    );

DailyLog _log({
  required DateTime date,
  required String mode,
  double distance = 10,
  String? carSubMode,
}) {
  return DailyLog(
    date: AppState.dateKey(date),
    transportMode: mode,
    carSubMode: carSubMode,
    transportDistance: distance,
    dietType: 'Low',
    meals: 3,
  );
}

void main() {
  test('transport keyword returns transport tips', () {
    final reply = ChatEngine.reply(
      userMsg: _userMessage('How can I reduce transportation emissions?'),
      appState: AppState(),
    );
    expect(reply.fromBot, isTrue);
    expect(reply.text.toLowerCase(), contains('public transport'));
  });

  test('food keyword returns food tips', () {
    final reply = ChatEngine.reply(
      userMsg: _userMessage('What about food?'),
      appState: AppState(),
    );
    expect(reply.text.toLowerCase(), anyOf(contains('meal'), contains('diet'),
        contains('plant')));
  });

  test('personalized intent reads user logs', () {
    final state = AppState();
    final today = DateTime.now();
    for (int i = 0; i < 5; i++) {
      state.saveDailyLog(_log(
        date: today.subtract(Duration(days: i)),
        mode: 'Car',
        carSubMode: 'PetrolAcOn',
        distance: 60,
      ));
    }
    final reply = ChatEngine.reply(
      userMsg: _userMessage('tips for me'),
      appState: state,
    );
    expect(reply.text.toLowerCase(),
        anyOf(contains('carpool'), contains('electric'), contains('bus')));
  });

  test('footprint intent explains top contributor', () {
    final state = AppState();
    final today = DateTime.now();
    // Heavy transport
    for (int i = 0; i < 5; i++) {
      state.saveDailyLog(_log(
        date: today.subtract(Duration(days: i)),
        mode: 'Car',
        carSubMode: 'PetrolAcOn',
        distance: 100,
      ));
    }
    final reply = ChatEngine.reply(
      userMsg: _userMessage('why is my footprint high?'),
      appState: state,
    );
    expect(reply.text.toLowerCase(), contains('transport'));
  });

  test('nonsense question returns fallback', () {
    final reply = ChatEngine.reply(
      userMsg: _userMessage('What is the meaning of life?'),
      appState: AppState(),
    );
    expect(reply.text.toLowerCase(), anyOf(contains('help'), contains('try')));
  });

  test('empty message returns fallback', () {
    final reply = ChatEngine.reply(
      userMsg: _userMessage(''),
      appState: AppState(),
    );
    expect(reply.fromBot, isTrue);
    expect(reply.text, isNotEmpty);
  });
}
