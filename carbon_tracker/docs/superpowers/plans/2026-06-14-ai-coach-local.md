# AI Coach (Local-Rule Engine) Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Add a 5th tab "AI Coach" to `MainShell` that lets the user chat with a local rule engine. The engine handles three flows: keyword-based tips, personalized recommendations based on `AppState.logs`, and footprint explanations. All messages persist to Firestore `users/{uid}/chatMessages/{msgId}`.

**Architecture:** New `ChatMessage` data class, new `ChatService` that owns all Firestore I/O for chat (no AuthService changes), new `ChatEngine` (private) that produces replies from a pure function, new `AiCoachScreen` with a bubble list and an input row. `MainShell` gets a 5th tab. The 3 example flows are matched with simple keyword regex; the engine is replaced entirely by Gemini in sub-project 6 with no UI changes.

**Tech Stack:** Flutter 3.x, Dart 3.x, `cloud_firestore`, `provider`, `flutter_test` + `fake_cloud_firestore` for tests. No new dependencies.

---

## File Structure

### New files
- `lib/models/chat_message.dart` — `ChatMessage` data class + toMap/fromMap.
- `lib/services/chat_service.dart` — `ChatService` (Firestore I/O) + private `ChatEngine` (pure reply logic).
- `lib/screens/ai_coach_screen.dart` — `AiCoachScreen` StatefulWidget with bubble list + input row.
- `test/services/chat_engine_test.dart` — engine logic tests.
- `test/widgets/ai_coach_screen_test.dart` — screen widget tests.

### Modified files
- `lib/screens/main_shell.dart` — add `AiCoachScreen` to `_screens`, add `_NavItem('AI Coach', Icons.chat_bubble_outline, 4)`.
- `SETUP_FIREBASE.md` — append the new `chatMessages` rule block.

---

## Task 1: `ChatMessage` data class

**Files:**
- Create: `lib/models/chat_message.dart`

- [ ] **Step 1: Implement the class**

Create `lib/models/chat_message.dart`:

```dart
import 'package:cloud_firestore/cloud_firestore.dart';

class ChatMessage {
  final String id;
  final String uid;
  final String text;
  final bool fromBot;
  final DateTime createdAt;

  const ChatMessage({
    required this.id,
    required this.uid,
    required this.text,
    required this.fromBot,
    required this.createdAt,
  });

  Map<String, dynamic> toMap() => {
        'uid': uid,
        'text': text,
        'fromBot': fromBot,
        'createdAt': Timestamp.fromDate(createdAt),
      };

  factory ChatMessage.fromMap(String id, Map<String, dynamic> m) {
    final ts = m['createdAt'];
    final createdAt = ts is Timestamp
        ? ts.toDate()
        : (ts is DateTime ? ts : DateTime.now());
    return ChatMessage(
      id: id,
      uid: m['uid'] as String,
      text: m['text'] as String,
      fromBot: m['fromBot'] as bool,
      createdAt: createdAt,
    );
  }
}
```

- [ ] **Step 2: Run analyze**

Run: `D:\flutter\flutter\bin\flutter analyze`
Expected: 0 errors, 0 new warnings.

---

## Task 2: `ChatEngine` with all 3 flows

**Files:**
- Modify: `lib/services/chat_service.dart` (create the file with the engine first; service comes next task).
- Test: `test/services/chat_engine_test.dart`

- [ ] **Step 1: Write the failing tests for the engine**

Create `test/services/chat_engine_test.dart`:

```dart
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
```

- [ ] **Step 2: Run tests to verify they fail**

Run: `D:\flutter\flutter\bin\flutter test test/services/chat_engine_test.dart`
Expected: FAIL — `ChatEngine` not defined.

- [ ] **Step 3: Implement `ChatEngine`**

Create `lib/services/chat_service.dart` with just the engine (service comes next task):

```dart
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import '../models/app_state.dart';
import '../models/chat_message.dart';

/// Pure reply logic. No I/O. Replaced by a Gemini-backed engine in
/// sub-project 6; the public surface ([ChatService.send]) stays the
/// same so no UI changes are required.
class ChatEngine {
  const ChatEngine();

  /// Returns the bot's reply to [userMsg]. The returned message has
  /// no [id] (the caller assigns one after Firestore persistence).
  static ChatMessage reply({
    required ChatMessage userMsg,
    required AppState appState,
  }) {
    final lower = userMsg.text.toLowerCase().trim();
    final replyText = _pickReply(lower, appState);
    return ChatMessage(
      id: '',
      uid: userMsg.uid,
      text: replyText,
      fromBot: true,
      createdAt: DateTime.now(),
    );
  }

  static String _pickReply(String lower, AppState appState) {
    if (lower.isEmpty) return _fallback();

    // 1. Personalized
    if (_matchesAny(lower, const [
      'improve',
      'tips for me',
      'for me',
      'my habits',
      'suggest',
    ])) {
      return _personalizedReply(appState);
    }

    // 2. Footprint explanation
    if (_matchesAny(lower, const [
      'why',
      'high',
      'footprint',
      'explain',
    ])) {
      if (appState.logs.isNotEmpty) {
        return _footprintReply(appState);
      }
    }

    // 3. Keyword tips (first match wins)
    if (_matchesAny(lower, const ['transport', 'car', 'bus', 'ride'])) {
      return _transportTips();
    }
    if (_matchesAny(lower, const ['food', 'eat', 'meal', 'diet', 'meat'])) {
      return _foodTips();
    }
    if (_matchesAny(lower, const ['energy', 'electricity', 'power', 'kwh'])) {
      return _energyTips();
    }
    if (_matchesAny(lower, const ['flight', 'fly', 'plane', 'airline'])) {
      return _flightTips();
    }
    if (_matchesAny(lower, const ['reduce', 'lower', 'less', 'save', 'cut'])) {
      return _reduceTips();
    }

    return _fallback();
  }

  static bool _matchesAny(String text, List<String> needles) {
    for (final n in needles) {
      if (text.contains(n)) return true;
    }
    return false;
  }

  // ── Replies ──────────────────────────────────────────────────────────────

  static String _fallback() {
    return "I can help with transport, food, energy, flights, and "
        "footprint questions. Try asking me how to reduce your transport "
        "emissions, or ask what you can improve based on your data.";
  }

  static String _transportTips() {
    return "🚲 Transport tips:\n"
        "• Use public transport, carpooling, cycling, or walking for short "
        "trips.\n"
        "• If you drive, choose the smallest practical car (e.g. "
        "Electric or Hybrid) and turn the AC off when you can.\n"
        "• Combine errands into one trip instead of several short ones.\n"
        "• Carpool twice a week — that alone can cut your transport "
        "emissions by ~20%.";
  }

  static String _foodTips() {
    return "🥗 Food tips:\n"
        "• Try 1-2 plant-based meals per week — beef has the highest "
        "carbon footprint per kg.\n"
        "• Reduce food waste: plan meals, freeze leftovers, buy only "
        "what you'll use.\n"
        "• Buy local & seasonal produce when possible.\n"
        "• Cut down on packaged single-use items; buy in bulk.";
  }

  static String _energyTips() {
    return "💡 Energy tips:\n"
        "• Turn off lights and unplug devices when not in use.\n"
        "• Switch to LED bulbs — they use ~75% less energy.\n"
        "• Set your AC to 24-26°C; every degree lower adds ~6% to the "
        "bill.\n"
        "• If buying appliances, choose high star-rating ones — they "
        "pay back in 1-2 years.";
  }

  static String _flightTips() {
    return "✈️ Flight tips:\n"
        "• Fly less. One round-trip economy flight can equal a year of "
        "car emissions.\n"
        "• Take the train for trips under 6 hours when possible.\n"
        "• Choose direct flights — takeoffs use the most fuel.\n"
        "• Pack lighter; aircraft burn more fuel with heavier loads.";
  }

  static String _reduceTips() {
    return "🌍 General reduction tips:\n"
        "• Audit your three biggest sources first (transport, food, "
        "energy).\n"
        "• Replace one habit per month — small changes stick.\n"
        "• Track your progress in this app so the wins show up.\n"
        "• Share what works with friends and family — the impact "
        "multiplies.";
  }

  static String _personalizedReply(AppState appState) {
    if (appState.logs.isEmpty) {
      return "I don't have any data for you yet. Log a few days and "
          "I'll give you personalized tips based on your habits.";
    }

    // Identify top 3 sources by current weekly percentages.
    final entries = <(String, double)>[
      ('Transport', appState.transportPercent * 100),
      ('Diet', appState.dietPercent * 100),
      ('Energy', appState.energyPercent * 100),
      ('Flights', appState.flightsPercent * 100),
    ]..sort((a, b) => b.$2.compareTo(a.$2));

    // Pick the top 3 with non-zero share.
    final top = entries.where((e) => e.$2 > 0.5).take(3).toList();
    if (top.isEmpty) {
      return "Based on your data, your weekly emissions are very low. "
          "Keep doing what you're doing!";
    }

    final weekly = appState.weeklyCarbon;
    final lines = StringBuffer();
    lines.writeln(
        "📊 Based on your last few weeks, your top sources of emissions "
        "are (weekly total: ${weekly.toStringAsFixed(1)} kg CO₂):");
    for (var i = 0; i < top.length; i++) {
      final e = top[i];
      lines.writeln(
          "${i + 1}. ${e.$1} (${e.$2.toStringAsFixed(0)}% of your "
          "footprint) — ${_tipFor(e.$1)}");
    }
    return lines.toString().trimRight();
  }

  static String _footprintReply(AppState appState) {
    final weekly = appState.weeklyCarbon;
    final entries = <(String, double)>[
      ('Transport', appState.transportPercent * 100),
      ('Diet', appState.dietPercent * 100),
      ('Energy', appState.energyPercent * 100),
      ('Flights', appState.flightsPercent * 100),
    ]..sort((a, b) => b.$2.compareTo(a.$2));
    final top = entries.first;
    return "🔍 Your weekly footprint is ${weekly.toStringAsFixed(1)} kg CO₂. "
        "The biggest contributor is ${top.$1} (${top.$2.toStringAsFixed(0)}%). "
        "${_tipFor(top.$1)} Want to drill into one source? Ask me about "
        "transport, food, energy, or flights.";
  }

  static String _tipFor(String source) {
    switch (source) {
      case 'Transport':
        return 'switching to carpool, bus, or cycling for short trips can '
            'cut it by 20-40%';
      case 'Diet':
        return '1-2 plant-based meals per week cuts food emissions by ~25%';
      case 'Energy':
        return 'turning off devices on standby and switching to LED saves '
            '~15%';
      case 'Flights':
        return 'fewer flights or train trips under 6h have the biggest '
            'single impact';
      default:
        return 'small consistent changes compound';
    }
  }
}
```

- [ ] **Step 4: Run tests to verify they pass**

Run: `D:\flutter\flutter\bin\flutter test test/services/chat_engine_test.dart`
Expected: PASS — 6 tests green.

---

## Task 3: `ChatService` with Firestore I/O

**Files:**
- Modify: `lib/services/chat_service.dart`

- [ ] **Step 1: Append the `ChatService` class**

Open `lib/services/chat_service.dart` and add at the bottom:

```dart
class ChatService {
  final FirebaseFirestore _fs;
  final AppState _appState;
  final String _uid;

  ChatService({
    required FirebaseFirestore firestore,
    required AppState appState,
    required String uid,
  })  : _fs = firestore,
        _appState = appState,
        _uid = uid;

  CollectionReference<Map<String, dynamic>> get _col =>
      _fs.collection('users').doc(_uid).collection('chatMessages');

  /// Returns the latest [limit] messages ordered newest-first.
  Future<List<ChatMessage>> loadHistory({int limit = 50}) async {
    try {
      final snap = await _col
          .orderBy('createdAt', descending: true)
          .limit(limit)
          .get();
      return snap.docs
          .map((d) => ChatMessage.fromMap(d.id, d.data()))
          .toList()
          .reversed
          .toList();
    } catch (e, st) {
      debugPrint('Could not load chat history for $_uid: $e');
      debugPrintStack(stackTrace: st);
      return const [];
    }
  }

  /// Persists the user's [text] as a message, then produces a bot
  /// reply via [ChatEngine.reply] and persists that too. Returns the
  /// bot's reply (so the caller can show it in the UI). On any I/O
  /// failure the in-memory ChatMessage is still returned to keep the
  /// chat flow going.
  Future<ChatMessage> send(String text) async {
    final trimmed = text.trim();
    final userMsg = ChatMessage(
      id: '',
      uid: _uid,
      text: trimmed,
      fromBot: false,
      createdAt: DateTime.now(),
    );
    final botMsg = ChatEngine.reply(
      userMsg: userMsg,
      appState: _appState,
    );

    // Persist both. Use best-effort writes; the in-memory copies stay
    // so the UI shows them even if Firestore rejects.
    try {
      final userDoc = await _col.add(userMsg.toMap());
      userMsg.toString();
      // Replace the empty id with the Firestore-assigned one.
      final persisted = ChatMessage(
        id: userDoc.id,
        uid: _uid,
        text: trimmed,
        fromBot: false,
        createdAt: userMsg.createdAt,
      );
      try {
        await _col.add(botMsg.toMap());
      } catch (e, st) {
        debugPrint('Could not persist bot reply: $e');
        debugPrintStack(stackTrace: st);
      }
      return botMsg;
    } catch (e, st) {
      debugPrint('Could not persist user message: $e');
      debugPrintStack(stackTrace: st);
      return botMsg;
    }
  }
}
```

- [ ] **Step 2: Run analyze**

Run: `D:\flutter\flutter\bin\flutter analyze`
Expected: 0 errors, 0 new warnings. (If `debugPrint` is unused-warned because of the `userMsg.toString()` line, replace that line with `// ignore: unused_local_variable` — actually, remove it; it was a leftover. Re-run analyze.)

- [ ] **Step 3: Run engine tests still green**

Run: `D:\flutter\flutter\bin\flutter test test/services/chat_engine_test.dart`
Expected: 6 tests still pass.

---

## Task 4: `AiCoachScreen`

**Files:**
- Create: `lib/screens/ai_coach_screen.dart`
- Test: `test/widgets/ai_coach_screen_test.dart`

- [ ] **Step 1: Write the failing widget test**

Create `test/widgets/ai_coach_screen_test.dart`:

```dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:carbon_tracker/models/app_state.dart';
import 'package:carbon_tracker/screens/ai_coach_screen.dart';
import 'package:carbon_tracker/services/chat_service.dart';

Widget _harness(AppState appState, ChatService chat) {
  return MaterialApp(
    home: MultiProvider(
      providers: [
        ChangeNotifierProvider<AppState>.value(value: appState),
        Provider<ChatService>.value(value: chat),
      ],
      child: const AiCoachScreen(),
    ),
  );
}

void main() {
  testWidgets('renders empty state', (tester) async {
    final fs = FakeFirebaseFirestore();
    final appState = AppState();
    final chat = ChatService(
      firestore: fs,
      appState: appState,
      uid: 'u1',
    );
    await tester.pumpWidget(_harness(appState, chat));
    await tester.pump();
    expect(find.textContaining("AI Coach"), findsOneWidget);
    expect(find.text('Send'), findsOneWidget);
  });

  testWidgets('sending a message adds a user bubble and a bot reply',
      (tester) async {
    final fs = FakeFirebaseFirestore();
    final appState = AppState();
    final chat = ChatService(
      firestore: fs,
      appState: appState,
      uid: 'u1',
    );
    await tester.pumpWidget(_harness(appState, chat));
    await tester.pump();

    await tester.enterText(find.byType(TextField), 'How can I reduce transport emissions?');
    await tester.tap(find.text('Send'));
    await tester.pumpAndSettle();

    expect(find.text('How can I reduce transport emissions?'), findsOneWidget);
    // Bot reply should mention public transport.
    expect(find.textContaining('public transport'), findsOneWidget);
  });

  testWidgets('empty send does nothing', (tester) async {
    final fs = FakeFirebaseFirestore();
    final appState = AppState();
    final chat = ChatService(
      firestore: fs,
      appState: appState,
      uid: 'u1',
    );
    await tester.pumpWidget(_harness(appState, chat));
    await tester.pump();
    await tester.tap(find.text('Send'));
    await tester.pump();
    expect(find.textContaining('🤖'), findsNothing);
  });
}
```

- [ ] **Step 2: Run tests to verify they fail**

Run: `D:\flutter\flutter\bin\flutter test test/widgets/ai_coach_screen_test.dart`
Expected: FAIL — `AiCoachScreen` not defined.

- [ ] **Step 3: Implement `AiCoachScreen`**

Create `lib/screens/ai_coach_screen.dart`:

```dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/app_state.dart';
import '../models/chat_message.dart';
import '../services/chat_service.dart';
import '../theme/app_theme.dart';
import '../widgets/animations.dart';

class AiCoachScreen extends StatefulWidget {
  const AiCoachScreen({super.key});

  @override
  State<AiCoachScreen> createState() => _AiCoachScreenState();
}

class _AiCoachScreenState extends State<AiCoachScreen> {
  final _controller = TextEditingController();
  final _scrollController = ScrollController();
  List<ChatMessage> _messages = [];
  bool _loading = true;
  bool _sending = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _controller.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final chat = context.read<ChatService>();
    final history = await chat.loadHistory();
    if (!mounted) return;
    setState(() {
      _messages = history;
      _loading = false;
    });
  }

  Future<void> _send() async {
    final text = _controller.text.trim();
    if (text.isEmpty || _sending) return;
    setState(() => _sending = true);

    final chat = context.read<ChatService>();
    final userMsg = ChatMessage(
      id: 'pending-${DateTime.now().millisecondsSinceEpoch}',
      uid: 'me',
      text: text,
      fromBot: false,
      createdAt: DateTime.now(),
    );
    setState(() {
      _messages = [..._messages, userMsg];
      _controller.clear();
    });
    _scrollToBottom();

    final bot = await chat.send(text);
    if (!mounted) return;
    setState(() {
      _messages = [..._messages, bot];
      _sending = false;
    });
    _scrollToBottom();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scrollController.hasClients) return;
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOut,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('AI Coach',
            style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: AppColors.primaryDark)),
        backgroundColor: AppColors.white,
        elevation: 0,
      ),
      body: Column(
        children: [
          Expanded(
            child: _loading
                ? const Center(
                    child: CircularProgressIndicator(strokeWidth: 2))
                : _messages.isEmpty
                    ? const _EmptyState()
                    : ListView.builder(
                        controller: _scrollController,
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 12),
                        itemCount: _messages.length,
                        itemBuilder: (context, i) {
                          return FadeInSlide(
                            delay: Duration.zero,
                            duration:
                                const Duration(milliseconds: 220),
                            child: _Bubble(message: _messages[i]),
                          );
                        },
                      ),
          ),
          _InputBar(
            controller: _controller,
            sending: _sending,
            onSend: _send,
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────

class _EmptyState extends StatelessWidget {
  const _EmptyState();
  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('🤖', style: TextStyle(fontSize: 64)),
            const SizedBox(height: 12),
            const Text("Hi! I'm your AI Coach.",
                style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: AppColors.primaryDark)),
            const SizedBox(height: 8),
            const Text(
              'Ask me anything about your carbon footprint — transport, '
              'food, energy, flights, or your data.',
              textAlign: TextAlign.center,
              style: TextStyle(
                  fontSize: 13, color: AppColors.textMedium, height: 1.5),
            ),
            const SizedBox(height: 16),
            const _SuggestionChips(),
          ],
        ),
      ),
    );
  }
}

class _SuggestionChips extends StatelessWidget {
  const _SuggestionChips();
  @override
  Widget build(BuildContext context) {
    final suggestions = const [
      'How can I reduce transport emissions?',
      'Tips for me',
      'Why is my footprint high?',
    ];
    return Wrap(
      alignment: WrapAlignment.center,
      spacing: 8,
      runSpacing: 8,
      children: suggestions
          .map((s) => GestureDetector(
                onTap: () {
                  final state = context.findAncestorStateOfType<
                      _AiCoachScreenState>();
                  state?._controller.text = s;
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: AppColors.white,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: AppColors.divider),
                  ),
                  child: Text(s,
                      style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.textMedium)),
                ),
              ))
          .toList(),
    );
  }
}

class _Bubble extends StatelessWidget {
  final ChatMessage message;
  const _Bubble({required this.message});

  @override
  Widget build(BuildContext context) {
    final isBot = message.fromBot;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment:
            isBot ? MainAxisAlignment.start : MainAxisAlignment.end,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (isBot) ...[
            Container(
              width: 32, height: 32,
              decoration: BoxDecoration(
                color: AppColors.primaryLight,
                shape: BoxShape.circle,
              ),
              child: const Center(
                child: Text('🤖', style: TextStyle(fontSize: 18)),
              ),
            ),
            const SizedBox(width: 8),
          ],
          Flexible(
            child: Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: isBot ? AppColors.white : AppColors.primary,
                borderRadius: BorderRadius.only(
                  topLeft: const Radius.circular(16),
                  topRight: const Radius.circular(16),
                  bottomLeft: Radius.circular(isBot ? 4 : 16),
                  bottomRight: Radius.circular(isBot ? 16 : 4),
                ),
                border: isBot ? Border.all(color: AppColors.divider) : null,
                boxShadow: isBot
                    ? [
                        BoxShadow(
                            color: Colors.black.withValues(alpha: 0.04),
                            blurRadius: 6)
                      ]
                    : null,
              ),
              child: Text(
                message.text,
                style: TextStyle(
                  fontSize: 14,
                  color: isBot ? AppColors.textDark : Colors.white,
                  height: 1.4,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _InputBar extends StatelessWidget {
  final TextEditingController controller;
  final bool sending;
  final VoidCallback onSend;
  const _InputBar({
    required this.controller,
    required this.sending,
    required this.onSend,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.white,
        border: Border(top: BorderSide(color: AppColors.divider)),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      child: SafeArea(
        top: false,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(
              child: TextField(
                controller: controller,
                minLines: 1,
                maxLines: 4,
                textInputAction: TextInputAction.newline,
                decoration: InputDecoration(
                  hintText: 'Ask the AI Coach…',
                  filled: true,
                  fillColor: AppColors.background,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(20),
                    borderSide: BorderSide.none,
                  ),
                  contentPadding: const EdgeInsets.symmetric(
                      horizontal: 14, vertical: 10),
                ),
              ),
            ),
            const SizedBox(width: 8),
            Material(
              color: AppColors.primary,
              shape: const CircleBorder(),
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: sending ? null : onSend,
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: sending
                      ? const SizedBox(
                          width: 18, height: 18,
                          child: CircularProgressIndicator(
                              strokeWidth: 2, color: Colors.white),
                        )
                      : const Icon(Icons.send,
                          color: Colors.white, size: 18),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
```

- [ ] **Step 4: Run tests to verify they pass**

Run: `D:\flutter\flutter\bin\flutter test test/widgets/ai_coach_screen_test.dart`
Expected: PASS — 3 tests green.

---

## Task 5: Wire AI Coach into MainShell

**Files:**
- Modify: `lib/screens/main_shell.dart`

- [ ] **Step 1: Add the import + screen entry + nav item**

Open `lib/screens/main_shell.dart`. Add the import after the existing screen imports (around line 6-9):

```dart
import 'ai_coach_screen.dart';
```

Find the `_screens` list (around line 23). Add the new screen as the 5th entry:

```dart
  final _screens = const [
    DashboardScreen(),
    DailyLogScreen(),
    ExtraInputScreen(),
    ProgressScreen(),
    AiCoachScreen(),
  ];
```

Find the `_NavItem` list inside `_SideDrawer` (search for `_NavItem('Progress'`). Add a new entry right after:

```dart
    _NavItem('AI Coach', Icons.chat_bubble_outline, 4),
```

- [ ] **Step 2: Run analyzer + full test suite**

Run: `D:\flutter\flutter\bin\flutter analyze`
Expected: 0 errors, 0 new warnings.

Run: `D:\flutter\flutter\bin\flutter test`
Expected: 109 pass / 0 fail (or 109 pass / 3 fail if pre-existing flakes resurface).

---

## Task 6: Update SETUP_FIREBASE.md with chatMessages rules

**Files:**
- Modify: `SETUP_FIREBASE.md`

- [ ] **Step 1: Append the new rule block**

Open `SETUP_FIREBASE.md` and append a new section (same heredoc-style as the previous additions). The block is **inside** the existing `match /databases/{database}/documents { ... }` wrapper, after the `dailyLogs` and `carbonScores` blocks:

```firestore
match /users/{userId}/chatMessages/{msgId} {
  allow read, write: if request.auth != null
    && request.auth.uid == userId;
}
```

- [ ] **Step 2: Verify**

Run: `tail -10 "D:/Carbon Tracker/carbon_tracker/carbon_tracker/SETUP_FIREBASE.md"`
Expected: the new rule block is at the bottom.

---

## Task 7: Final verification

- [ ] **Step 1: Run analyzer one last time**

Run: `D:\flutter\flutter\bin\flutter analyze`
Expected: 0 errors, 0 new warnings.

- [ ] **Step 2: Run full test suite**

Run: `D:\flutter\flutter\bin\flutter test`
Expected: 109 + 6 engine + 3 screen = 118 pass; 0 fail (or 3 pre-existing flakes if any).

- [ ] **Step 3: On-device smoke**

Run: `D:\flutter\flutter\bin\flutter run -d <device-id>`

Walk through:
- Bottom nav: 5 tabs. Tap "AI Coach" → empty state.
- Tap a suggestion chip → text fills in. Tap Send → user bubble + bot reply.
- Type "How can I reduce transport emissions?" → reply mentions public transport, carpool, cycling.
- Type "tips for me" → reply with the user's top 3 sources.
- Type "Why is my footprint high?" → reply references transport/diet/etc.
- Sign out → sign back in → chat history loads.
- Firestore Console → `users/{uid}/chatMessages/` shows the 2 user + 2 bot messages (or 4 if smoke tested both flows).

---

## Self-Review Notes

**Spec coverage:**
- 5th tab: Task 5.
- 3 example flows: Task 2.
- Chat history persistence: Task 3.
- Empty state + suggestion chips: Task 4.
- Firestore rule: Task 6.
- Tests for engine + screen: Tasks 2 + 4.

**Type consistency:**
- `ChatMessage` defined Task 1; used Tasks 2, 3, 4.
- `ChatEngine.reply(userMsg, appState)` defined Task 2; called from `ChatService.send` Task 3; tested in `chat_engine_test.dart` Task 2.
- `ChatService(firestore, appState, uid)` defined Task 3; used in screen Task 4; tested in screen test Task 4.
- `AiCoachScreen` constructed with no args in MainShell (Task 5); receives `ChatService` from `context.read` inside (Task 4).

**Placeholders:** none.

**Risks:** the `ChatService.send` returns `botMsg` but the in-memory `userMsg` has an empty id. If the user immediately reloads history before the Firestore write completes, the user bubble won't be in the persisted list. The screen keeps its own in-memory copy so this is invisible to the user. Documented in code.
