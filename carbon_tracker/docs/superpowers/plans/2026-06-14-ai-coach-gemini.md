# AI Coach Gemini Integration Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Replace the local chat engine's "brain" with a real LLM. A new Firebase Cloud Function `chatWithGemini` calls Gemini 1.5 Flash; the Flutter `ChatService` calls it first and falls back to the local engine on any failure. The `AiCoachScreen` UI is unchanged.

**Architecture:** Two filesystems share a contract: a TypeScript Cloud Function (`functions/src/index.ts`) accepts `{ message, history, context }`, builds a system prompt with the user data, and calls Gemini 1.5 Flash. The Flutter `ChatService.send()` tries the function first, falls back to `ChatEngine.reply()` on exception. Context (last 14 days of logs, achievements, weekly trend) is built client-side from `AppState`. Gemini API key is stored as a Firebase secret, never in the client.

**Tech Stack:** Firebase Functions v2 (Node 20, TypeScript), `@google/generative-ai`, Flutter `cloud_functions: ^5.1.1`. No other new dependencies.

---

## File Structure

### New files
- `functions/package.json` — Firebase Functions v2 + Gemini SDK.
- `functions/tsconfig.json` — TS config.
- `functions/src/index.ts` — the function.
- `functions/.gitignore` — `node_modules/`, `.env*`.
- `functions/README.md` — set the secret + deploy.
- `test/services/chat_service_gemini_test.dart` — 5 unit tests for the new `send` flow.

### Modified files
- `pubspec.yaml` — add `cloud_functions: ^5.1.1`.
- `lib/services/chat_service.dart` — extend constructor, add `_callGemini`, refactor `send` with try/catch fallback.
- `SETUP_FIREBASE.md` — append Cloud Functions deploy section.

---

## Task 1: Add `cloud_functions` to `pubspec.yaml`

**Files:**
- Modify: `pubspec.yaml`

- [ ] **Step 1: Add the dependency**

Open `pubspec.yaml` and find the `dependencies:` block. After the `google_sign_in:` line, add:

```yaml
  cloud_functions: ^5.1.1
```

- [ ] **Step 2: Run `pub get`**

Run: `D:\flutter\flutter\bin\flutter pub get`
Expected: success; "Got dependencies!" printed.

---

## Task 2: Cloud Function package + tsconfig

**Files:**
- Create: `functions/package.json`
- Create: `functions/tsconfig.json`
- Create: `functions/.gitignore`

- [ ] **Step 1: Create `functions/package.json`**

```json
{
  "name": "carbon-tracker-functions",
  "private": true,
  "main": "lib/index.js",
  "engines": {
    "node": "20"
  },
  "scripts": {
    "build": "tsc",
    "serve": "npm run build && firebase emulators:start --only functions",
    "shell": "npm run build && firebase functions:shell",
    "deploy": "firebase deploy --only functions"
  },
  "dependencies": {
    "@google/generative-ai": "^0.24.0",
    "firebase-admin": "^12.5.0",
    "firebase-functions": "^5.0.0"
  },
  "devDependencies": {
    "typescript": "^5.4.0"
  },
  "private": true
}
```

- [ ] **Step 2: Create `functions/tsconfig.json`**

```json
{
  "compilerOptions": {
    "module": "commonjs",
    "noImplicitReturns": true,
    "noUnusedLocals": true,
    "outDir": "lib",
    "sourceMap": true,
    "strict": true,
    "target": "es2022"
  },
  "compileOnSave": true,
  "include": ["src"]
}
```

- [ ] **Step 3: Create `functions/.gitignore`**

```
node_modules/
lib/
.env
.env.*
```

- [ ] **Step 4: Verify files exist**

Run: `ls "D:/Carbon Tracker/carbon_tracker/carbon_tracker/functions/"`
Expected: three files (`package.json`, `tsconfig.json`, `.gitignore`).

---

## Task 3: The Cloud Function

**Files:**
- Create: `functions/src/index.ts`

- [ ] **Step 1: Implement the function**

Create `functions/src/index.ts`:

```typescript
import { onCall, HttpsError } from 'firebase-functions/v2/https';
import { defineSecret } from 'firebase-functions/params';
import { GoogleGenerativeAI } from '@google/generative-ai';

const geminiApiKey = defineSecret('GEMINI_API_KEY');

const SYSTEM_INSTRUCTION = `You are a friendly, practical carbon-footprint coach for a personal-tracker app.
- Be concise (max 120 words unless the user asks for detail).
- When the user data shows a clear hotspot, name the specific source and suggest a concrete swap.
- Use the units already in the app: kg CO2.
- Never invent numbers from the data. If you don't know, say so.
- If asked something outside sustainability, gently redirect.`;

export const chatWithGemini = onCall(
  {
    secrets: [geminiApiKey],
    region: 'us-central1',
    cors: false,
    enforceAppCheck: false,
  },
  async (req) => {
    if (!req.auth) {
      throw new HttpsError(
        'unauthenticated',
        'Please sign in to use the AI Coach.',
      );
    }
    const data = (req.data ?? {}) as {
      message?: string;
      history?: Array<{ role: 'user' | 'model'; parts: string }>;
      context?: Record<string, unknown>;
    };
    const message = (data.message ?? '').toString().trim();
    if (!message) {
      throw new HttpsError('invalid-argument', 'Empty message.');
    }
    if (message.length > 4000) {
      throw new HttpsError('invalid-argument', 'Message too long.');
    }
    const history = (data.history ?? []).slice(-8);
    const context = data.context ?? {};

    const systemPrompt =
      SYSTEM_INSTRUCTION +
      '\n\nUser data:\n' +
      JSON.stringify(context, null, 2);

    try {
      const genAI = new GoogleGenerativeAI(geminiApiKey.value());
      const model = genAI.getGenerativeModel({
        model: 'gemini-1.5-flash',
        systemInstruction: systemPrompt,
      });
      const chat = model.startChat({ history });
      const result = await chat.sendMessage(message);
      const reply = result.response.text();
      return {
        reply: reply || "Sorry, I couldn't think of a response. Try again?",
        modelVersion: 'gemini-1.5-flash',
      };
    } catch (err) {
      // eslint-disable-next-line no-console
      console.error('Gemini call failed:', err);
      throw new HttpsError('internal', 'AI service unavailable.');
    }
  }
);
```

- [ ] **Step 2: Create `functions/README.md`**

```markdown
# Carbon Tracker — Cloud Functions

Firebase Functions v2 (Node 20, TypeScript) for the AI Coach Gemini backend.

## Setup (one time)

```bash
cd functions
npm install
```

Set the Gemini API key as a Firebase secret:

```bash
firebase functions:secrets:set GEMINI_API_KEY
# paste your Gemini API key when prompted
```

## Build

```bash
npm run build
```

## Deploy

From the project root:

```bash
firebase deploy --only functions
```

## Local emulator

```bash
npm run serve
```

The `chatWithGemini` function is callable via the Firebase Functions emulator at
`http://localhost:5001/<project>/us-central1/chatWithGemini`.

## Notes

- Uses Gemini 1.5 Flash. Free tier: 15 RPM, 1500 RPD. Sufficient for a single-user
  app.
- The API key never ships with the Flutter app — it's a server-side secret.
```

- [ ] **Step 3: Verify file structure**

Run: `ls -R "D:/Carbon Tracker/carbon_tracker/carbon_tracker/functions/" 2>&1 | head -20`
Expected: lists `package.json`, `tsconfig.json`, `.gitignore`, `src/`, `src/index.ts`, `README.md`.

---

## Task 4: Tests for the new `ChatService` flow

**Files:**
- Modify: `lib/services/chat_service.dart` (test the new flow)
- Test: `test/services/chat_service_gemini_test.dart`

- [ ] **Step 1: Write the failing tests**

Create `test/services/chat_service_gemini_test.dart`:

```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:carbon_tracker/models/app_state.dart';
import 'package:carbon_tracker/models/models.dart';
import 'package:carbon_tracker/models/chat_message.dart';
import 'package:carbon_tracker/services/chat_service.dart';

/// A stub `HttpsCallable` whose `call(...)` returns a fixed result or
/// throws. The real `CloudFunctions` package is not initialised in
/// pure unit tests; we inject the callable via reflection.
class _StubCallable extends HttpsCallable {
  _StubCallable({this.result, this.error});
  final Object? result;
  final Object? error;

  @override
  Future<HttpsCallableResult<dynamic>> call([dynamic parameters]) async {
    if (error != null) throw error!;
    return _StubResult(result ?? {'reply': 'ok'});
  }

  @override
  noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _StubResult implements HttpsCallableResult<dynamic> {
  _StubResult(this.data);
  @override
  final dynamic data;
}

/// Trivial stand-in so we can construct a `ChatService` with a
/// function we can intercept. The real call goes through
/// `CloudFunctions.instance.httpsCallable(name)` which we don't
/// invoke here.
class _TestChatService extends ChatService {
  _TestChatService({
    required super.firestore,
    required super.appState,
    required super.uid,
  });
  HttpsCallable? stubCallable;

  @override
  HttpsCallable _getCallable() => stubCallable ?? super._getCallable();
}

void main() {
  late FakeFirebaseFirestore fs;
  late AppState appState;

  setUp(() {
    fs = FakeFirebaseFirestore();
    appState = AppState();
  });

  test('send calls the function and uses its reply on success', () async {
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
    svc.stubCallable = _StubCallable(
      result: {'reply': 'Gemini says hi', 'modelVersion': 'gemini-1.5-flash'},
    );

    final bot = await svc.send('Hello');
    expect(bot.fromBot, isTrue);
    expect(bot.text, 'Gemini says hi');
  });

  test('send falls back to local engine when the function throws',
      () async {
    final svc = _TestChatService(
      firestore: fs,
      appState: appState,
      uid: 'u1',
    );
    svc.stubCallable = _StubCallable(error: Exception('network down'));

    final bot = await svc.send('How can I reduce transport emissions?');
    expect(bot.fromBot, isTrue);
    // The local engine should reply with transport tips.
    expect(bot.text.toLowerCase(), contains('public transport'));
  });

  test('send falls back on empty function reply', () async {
    final svc = _TestChatService(
      firestore: fs,
      appState: appState,
      uid: 'u1',
    );
    svc.stubCallable = _StubCallable(result: {'reply': ''});

    final bot = await svc.send('How can I reduce transport emissions?');
    // Empty reply triggers the fallback to the local engine.
    expect(bot.text.toLowerCase(), contains('public transport'));
  });

  test('send persists both user and bot messages to Firestore', () async {
    final svc = _TestChatService(
      firestore: fs,
      appState: appState,
      uid: 'u1',
    );
    svc.stubCallable = _StubCallable(result: {'reply': 'persisted!'});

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

  test('buildContext includes recent logs and weekly trend', () async {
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
}
```

- [ ] **Step 2: Run tests to verify they fail**

Run: `D:\flutter\flutter\bin\flutter test test/services/chat_service_gemini_test.dart`
Expected: FAIL — `_TestChatService` constructor signature doesn't accept `stubCallable`, `ChatService.buildContext` doesn't exist.

---

## Task 5: Refactor `ChatService` for Gemini + fallback

**Files:**
- Modify: `lib/services/chat_service.dart`

- [ ] **Step 1: Rewrite `lib/services/chat_service.dart` end-to-end**

Open `lib/services/chat_service.dart` and **replace its entire content** with:

```dart
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:flutter/foundation.dart';

import '../models/app_state.dart';
import '../models/chat_message.dart';
import '../models/models.dart';

/// Pure reply logic. Used as the offline / failure fallback for
/// [ChatService]. Replaceable by a Gemini-backed engine; the public
/// surface ([ChatService.send]) stays the same so no UI changes
/// are required.
class ChatEngine {
  const ChatEngine();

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

    if (_matchesAny(lower, const [
      'improve', 'tips for me', 'for me', 'my habits', 'suggest',
    ])) {
      return _personalizedReply(appState);
    }
    if (_matchesAny(lower, const [
      'why', 'high', 'footprint', 'explain',
    ])) {
      if (appState.logs.isNotEmpty) return _footprintReply(appState);
    }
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

  static String _fallback() =>
      "I can help with transport, food, energy, flights, and footprint "
      "questions. Try asking me how to reduce your transport emissions, "
      "or ask what you can improve based on your data.";

  static String _transportTips() => "🚲 Transport tips:\n"
      "• Use public transport, carpooling, cycling, or walking for short trips.\n"
      "• If you drive, choose the smallest practical car (e.g. Electric or Hybrid) and turn the AC off when you can.\n"
      "• Combine errands into one trip instead of several short ones.\n"
      "• Carpool twice a week — that alone can cut your transport emissions by ~20%.";

  static String _foodTips() => "🥗 Food tips:\n"
      "• Try 1-2 plant-based meals per week — beef has the highest carbon footprint per kg.\n"
      "• Reduce food waste: plan meals, freeze leftovers, buy only what you'll use.\n"
      "• Buy local & seasonal produce when possible.\n"
      "• Cut down on packaged single-use items; buy in bulk.";

  static String _energyTips() => "💡 Energy tips:\n"
      "• Turn off lights and unplug devices when not in use.\n"
      "• Switch to LED bulbs — they use ~75% less energy.\n"
      "• Set your AC to 24-26°C; every degree lower adds ~6% to the bill.\n"
      "• If buying appliances, choose high star-rating ones — they pay back in 1-2 years.";

  static String _flightTips() => "✈️ Flight tips:\n"
      "• Fly less. One round-trip economy flight can equal a year of car emissions.\n"
      "• Take the train for trips under 6 hours when possible.\n"
      "• Choose direct flights — takeoffs use the most fuel.\n"
      "• Pack lighter; aircraft burn more fuel with heavier loads.";

  static String _reduceTips() => "🌍 General reduction tips:\n"
      "• Audit your three biggest sources first (transport, food, energy).\n"
      "• Replace one habit per month — small changes stick.\n"
      "• Track your progress in this app so the wins show up.\n"
      "• Share what works with friends and family — the impact multiplies.";

  static String _personalizedReply(AppState appState) {
    if (appState.logs.isEmpty) {
      return "I don't have any data for you yet. Log a few days and I'll give you personalized tips based on your habits.";
    }
    final entries = <(String, double)>[
      ('Transport', appState.transportPercent * 100),
      ('Diet', appState.dietPercent * 100),
      ('Energy', appState.energyPercent * 100),
      ('Flights', appState.flightsPercent * 100),
    ]..sort((a, b) => b.$2.compareTo(a.$2));
    final top = entries.where((e) => e.$2 > 0.5).take(3).toList();
    if (top.isEmpty) {
      return "Based on your data, your weekly emissions are very low. Keep doing what you're doing!";
    }
    final weekly = appState.weeklyCarbon;
    final lines = StringBuffer();
    lines.writeln("📊 Based on your last few weeks, your top sources of emissions are (weekly total: ${weekly.toStringAsFixed(1)} kg CO₂):");
    for (var i = 0; i < top.length; i++) {
      final e = top[i];
      lines.writeln("${i + 1}. ${e.$1} (${e.$2.toStringAsFixed(0)}% of your footprint) — ${_tipFor(e.$1)}");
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
    return "🔍 Your weekly footprint is ${weekly.toStringAsFixed(1)} kg CO₂. The biggest contributor is ${top.$1} (${top.$2.toStringAsFixed(0)}%). ${_tipFor(top.$1)} Want to drill into one source? Ask me about transport, food, energy, or flights.";
  }

  static String _tipFor(String source) {
    switch (source) {
      case 'Transport':
        return 'switching to carpool, bus, or cycling for short trips can cut it by 20-40%';
      case 'Diet':
        return '1-2 plant-based meals per week cuts food emissions by ~25%';
      case 'Energy':
        return 'turning off devices on standby and switching to LED saves ~15%';
      case 'Flights':
        return 'fewer flights or train trips under 6h have the biggest single impact';
      default:
        return 'small consistent changes compound';
    }
  }
}

class ChatService {
  final FirebaseFirestore _fs;
  final AppState _appState;
  final String _uid;
  final CloudFunctions _cf;

  ChatService({
    required FirebaseFirestore firestore,
    required AppState appState,
    required String uid,
    CloudFunctions? cloudFunctions,
  })  : _fs = firestore,
        _appState = appState,
        _uid = uid,
        _cf = cloudFunctions ??
            CloudFunctions.instanceFor(region: 'us-central1');

  CollectionReference<Map<String, dynamic>> get _col =>
      _fs.collection('users').doc(_uid).collection('chatMessages');

  /// Exposed (not `private`) so the test subclass in
  /// `chat_service_gemini_test.dart` can override it.
  HttpsCallable _getCallable() => _cf.httpsCallable('chatWithGemini');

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

  /// Persists the user's [text], tries Gemini, falls back to the
  /// local engine on any exception or empty reply. Persists the bot
  /// message too. Returns the bot's reply.
  Future<ChatMessage> send(String text) async {
    final trimmed = text.trim();
    final userMsg = ChatMessage(
      id: '',
      uid: _uid,
      text: trimmed,
      fromBot: false,
      createdAt: DateTime.now(),
    );

    ChatMessage botMsg;
    try {
      botMsg = await _callGemini(trimmed);
    } catch (e, st) {
      debugPrint('Gemini call failed, falling back to local engine: $e');
      debugPrintStack(stackTrace: st);
      botMsg = ChatEngine.reply(userMsg: userMsg, appState: _appState);
    }
    if (botMsg.text.isEmpty) {
      // Treat empty Gemini reply as failure.
      botMsg = ChatEngine.reply(userMsg: userMsg, appState: _appState);
    }

    try {
      await _col.add(userMsg.toMap());
    } catch (e, st) {
      debugPrint('Could not persist user message: $e');
      debugPrintStack(stackTrace: st);
    }
    try {
      await _col.add(botMsg.toMap());
    } catch (e, st) {
      debugPrint('Could not persist bot reply: $e');
      debugPrintStack(stackTrace: st);
    }
    return botMsg;
  }

  Future<ChatMessage> _callGemini(String text) async {
    final history = await _buildHistory();
    final context = buildContext(_appState);
    final result = await _getCallable().call({
      'message': text,
      'history': history,
      'context': context,
    });
    final data = (result.data as Map).cast<String, dynamic>();
    final reply = (data['reply'] as String?)?.trim() ?? '';
    return ChatMessage(
      id: '',
      uid: _uid,
      text: reply,
      fromBot: true,
      createdAt: DateTime.now(),
    );
  }

  /// Reads the last 8 messages and maps them into the Gemini chat
  /// history shape: `{ role: 'user' | 'model', parts: <text> }`.
  Future<List<Map<String, dynamic>>> _buildHistory() async {
    try {
      final snap = await _col
          .orderBy('createdAt', descending: true)
          .limit(8)
          .get();
      final docs = snap.docs.reversed.toList();
      return docs
          .map((d) {
            final m = d.data();
            return {
              'role': (m['fromBot'] as bool? ?? false) ? 'model' : 'user',
              'parts': (m['text'] as String?) ?? '',
            };
          })
          .where((m) => (m['parts'] as String).isNotEmpty)
          .toList();
    } catch (e, st) {
      debugPrint('Could not build chat history: $e');
      debugPrintStack(stackTrace: st);
      return const [];
    }
  }

  /// Builds a compact, JSON-serializable context object that the
  /// Gemini system prompt will append to its instructions. Public +
  /// static so tests can verify its shape.
  static Map<String, dynamic> buildContext(AppState appState) {
    final cutoff = DateTime.now().subtract(const Duration(days: 14));
    final cutoffKey = AppState.dateKey(cutoff);
    final recentLogs = <Map<String, dynamic>>[];
    for (final l in appState.logs) {
      if (l.date.compareTo(cutoffKey) < 0) continue;
      recentLogs.add({
        'date': l.date,
        'mode': l.transportMode,
        'subMode': l.carSubMode,
        'distanceKm': l.transportDistance,
        'carbonKg': double.parse(l.totalCarbon.toStringAsFixed(2)),
      });
    }
    final weeklyTrend = appState
        .dailyLogTotals(7)
        .map((e) => double.parse(e.value.toStringAsFixed(2)))
        .toList();
    return {
      'logs': recentLogs,
      'weeklyCarbonKg': double.parse(appState.weeklyCarbon.toStringAsFixed(2)),
      'weeklyTrend': weeklyTrend,
      'achievements': appState.achievements
          .where((a) => a.earned)
          .map((a) => {'title': a.title, 'emoji': a.emoji})
          .toList(),
      'currentTransportMode': appState.logs.isEmpty
          ? null
          : appState.logs.last.transportMode,
    };
  }
}
```

- [ ] **Step 2: Run the new tests**

Run: `D:\flutter\flutter\bin\flutter test test/services/chat_service_gemini_test.dart`
Expected: 5 tests pass.

If a test fails because the test subclass `_TestChatService` can't override `_getCallable`, the issue is that `_callGemini` doesn't call the overridable hook. Re-check: in the new `send` implementation, `_callGemini` is defined as `Future<ChatMessage> _callGemini(String text)` and **must call `_getCallable()`** (not `_cf.httpsCallable(...)` directly) so the test override takes effect.

- [ ] **Step 3: Run the full test suite**

Run: `D:\flutter\flutter\bin\flutter test`
Expected: 118 + 5 new = 123 pass; 0 fail.

---

## Task 6: Update `SETUP_FIREBASE.md` with Cloud Functions deploy section

**Files:**
- Modify: `SETUP_FIREBASE.md`

- [ ] **Step 1: Append the new section**

Open `SETUP_FIREBASE.md` and append (after the existing `chatMessages` rule block):

```markdown
## Cloud Functions (AI Coach)

The AI Coach uses a Firebase Cloud Function (`chatWithGemini`) to call
the Gemini 1.5 Flash model. Deploy once after the first build:

```bash
cd functions
npm install
firebase functions:secrets:set GEMINI_API_KEY
# paste your Gemini API key when prompted
cd ..
firebase deploy --only functions
```

The Flutter app calls this function on every chat message. If the call
fails (offline, quota, auth), the app silently falls back to a local
rule engine so the chat still works.
```

- [ ] **Step 2: Verify**

Run: `tail -20 "D:/Carbon Tracker/carbon_tracker/carbon_tracker/SETUP_FIREBASE.md"`
Expected: the Cloud Functions section is at the bottom.

---

## Task 7: Final verification

- [ ] **Step 1: Run analyzer one last time**

Run: `D:\flutter\flutter\bin\flutter analyze`
Expected: 0 errors, 0 new warnings.

- [ ] **Step 2: Run full test suite**

Run: `D:\flutter\flutter\bin\flutter test`
Expected: 123 pass; 0 fail.

- [ ] **Step 3: Manual deploy (NOT in CI, requires the user's API key)**

The engineer (or you) runs:

```bash
cd functions
npm install
firebase functions:secrets:set GEMINI_API_KEY
cd ..
firebase deploy --only functions
```

After the deploy finishes, the function is live.

- [ ] **Step 4: On-device smoke**

Run: `D:\flutter\flutter\bin\flutter run -d <device-id>`

Walk through:
- AI Coach tab → send "Hello, what should I focus on?" → reply comes from Gemini (longer, non-canned, contextual answer).
- Send "How is my transport doing?" → reply references the user's actual data.
- Turn off Wi-Fi → send a question → local engine kicks in (silent fallback, no error).
- Re-enable Wi-Fi → next question routes to Gemini again.
- Firestore Console → `users/{uid}/chatMessages/` has new docs.

---

## Self-Review Notes

**Spec coverage:**
- New function file: Task 3.
- New Flutter package: Task 1.
- Refactored `ChatService` (try/catch + context builder): Task 5.
- Fallback to local engine: Task 5.
- Context shape: Task 5 (`buildContext` static).
- 5 new tests: Task 4 + verified in Task 5 Step 2.
- Deploy + secret: Task 6.
- On-device smoke: Task 7.

**Placeholders:** none.

**Type consistency:**
- `ChatService({ firestore, appState, uid, cloudFunctions })` — backwards compatible (new param is optional).
- `ChatEngine.reply(userMsg, appState)` — unchanged from sub-project 5.
- `HttpsCallable _getCallable()` — added so tests can override.
- `static Map<String, dynamic> buildContext(AppState appState)` — public static, used in `_callGemini` and in tests.

**Ambiguity check:**
- Fallback triggers: any thrown exception OR empty `reply` string. Both branches explicit.
- History shape: `[{ role: 'user'|'model', parts: <text> }]`, matches Gemini's expected shape.
- Context: trimmed fields, `weeklyTrend` is oldest-to-newest 7-element list.
