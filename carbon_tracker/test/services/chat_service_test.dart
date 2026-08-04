import 'package:flutter_test/flutter_test.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:carbon_tracker/models/app_state.dart';
import 'package:carbon_tracker/models/models.dart';
import 'package:carbon_tracker/services/chat_service.dart';
import 'package:carbon_tracker/services/groq_client.dart';

/// Test double: overrides [complete] to return a fixed result or
/// throw. Lives in the test file because it has no production
/// code path.
class _StubGroqClient extends GroqClient {
  _StubGroqClient({this.result, this.error});
  final String? result;
  final Object? error;

  @override
  Future<String?> complete({
    required List<Map<String, String>> messages,
    double temperature = 0.4,
    int maxTokens = 400,
    Duration timeout = const Duration(seconds: 15),
  }) async {
    if (error != null) throw error!;
    return result;
  }
}

/// Subclass [ChatService] that returns a stub [GroqClient] from
/// [getClient] so the production [GroqClient] never touches the
/// network.
class _TestChatService extends ChatService {
  _TestChatService({
    required super.firestore,
    required super.appState,
    required super.uid,
  });

  GroqClient? stubClient;

  @override
  GroqClient getClient() => stubClient ?? _StubGroqClient();
}

void main() {
  late FakeFirebaseFirestore fs;
  late AppState appState;

  setUp(() {
    fs = FakeFirebaseFirestore();
    appState = AppState();
  });

  test('send calls Groq and uses its reply on success', () async {
    appState.saveDailyLog(DailyLog(
      date: '2026-06-15',
      transportMode: 'Bus',
      transportDistance: 10,
      dietType: 'Low',
      meals: 3,
    ));
    final svc = _TestChatService(
      firestore: fs,
      appState: appState,
      uid: 'u1',
    );
    svc.stubClient = _StubGroqClient(result: 'Groq says hi');

    final bot = await svc.send('Hello');
    expect(bot.fromBot, isTrue);
    expect(bot.text, 'Groq says hi');
  });

  test('send falls back to local engine when Groq throws', () async {
    final svc = _TestChatService(
      firestore: fs,
      appState: appState,
      uid: 'u1',
    );
    svc.stubClient = _StubGroqClient(error: Exception('network down'));

    final bot = await svc.send('How can I reduce transport emissions?');
    expect(bot.fromBot, isTrue);
    expect(bot.text.toLowerCase(), contains('public transport'));
  });

  test('send falls back on empty Groq reply', () async {
    final svc = _TestChatService(
      firestore: fs,
      appState: appState,
      uid: 'u1',
    );
    svc.stubClient = _StubGroqClient(result: '');

    final bot = await svc.send('How can I reduce transport emissions?');
    expect(bot.text.toLowerCase(), contains('public transport'));
  });

  test('send persists both user and bot messages to Firestore', () async {
    final svc = _TestChatService(
      firestore: fs,
      appState: appState,
      uid: 'u1',
    );
    svc.stubClient = _StubGroqClient(result: 'persisted!');

    await svc.send('save me');
    final all = await fs
        .collection('users')
        .doc('u1')
        .collection('chatMessages')
        .get();
    expect(all.docs, hasLength(2));
    expect(all.docs.where((d) => d.data()['fromBot'] == false), hasLength(1));
    expect(all.docs.where((d) => d.data()['fromBot'] == true), hasLength(1));
  });

  test('buildContext includes recent logs and weekly trend', () {
    final today = DateTime.now();
    for (int i = 0; i < 3; i++) {
      appState.saveDailyLog(DailyLog(
        date: AppState.dateKey(today.subtract(Duration(days: i))),
        transportMode: 'Car',
        carSubMode: 'PetrolAcOn',
        transportDistance: 10,
        dietType: 'Low',
        meals: 3,
      ));
    }
    final ctx = ChatService.buildContext(appState);
    expect(ctx, isA<Map>());
    expect(ctx['logs'], isA<List>());
    expect((ctx['logs'] as List).length, 3);
    expect(ctx['weeklyCarbonKg'], isA<num>());
    expect(ctx['weeklyTrend'], isA<List>());
  });

  test('GroqClient endpoint and model are exposed as constants', () {
    expect(GroqClient.defaultEndpoint,
        'https://api.groq.com/openai/v1/chat/completions');
    expect(GroqClient.defaultModel, 'llama-3.1-8b-instant');
  });
}
