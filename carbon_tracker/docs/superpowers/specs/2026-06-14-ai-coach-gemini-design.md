# Sub-project 6 — AI Coach (Gemini Integration) — Design

## Context

Sub-project 5 delivered a local-rule chat engine that handles 3 example flows via keyword matching and a few canned reply strings. That's fine for offline / failure / cost reasons, but the assistant is dumb. This sub-project replaces the bot's "brain" with a real LLM (Gemini 1.5 Flash) called from a Firebase Cloud Function. The Flutter `ChatService` swaps its `send` implementation: it now calls the function first, falls back to the local `ChatEngine` on any exception, and the UI is unchanged.

The earlier sub-project 2 ("Cloud Functions") was planned as a separate workstream but was never built. The function in this sub-project is the first piece of Cloud Functions infrastructure for the project; future sub-projects (carbon calc, achievement generation, scheduled notifications) will land in the same `functions/` directory.

## Decisions (from user)

- **API key:** Stored as a Firebase Functions secret (`GEMINI_API_KEY`). Never sent to the client.
- **Transport:** `firebase_functions` `onCall` + the Flutter `cloud_functions` package. Auth via the user's Firebase ID token.
- **Context:** Last 14 days of logs + recent achievements + the weekly trend.
- **Fallback:** Local `ChatEngine.reply()` if the function call throws or the device is offline.

## Architecture

### New Cloud Function — `functions/src/index.ts`

Firebase Functions v2 (Node 20, TypeScript). Single exported function `chatWithGemini`:

```typescript
import { onCall, HttpsError } from 'firebase-functions/v2/https';
import { defineSecret } from 'firebase-functions/params';
import { GoogleGenerativeAI } from '@google/generative-ai';

const geminiApiKey = defineSecret('GEMINI_API_KEY');

const SYSTEM_INSTRUCTION = `You are a friendly, practical carbon-footprint coach for a personal-tracker app.
- Be concise (max 120 words unless the user asks for detail).
- When the user data shows a clear hotspot, name the specific source and suggest a concrete swap.
- Use the units already in the app: kg CO₂.
- Never invent numbers from the data. If you don't know, say so.
- If asked something outside sustainability, gently redirect.`;

export const chatWithGemini = onCall(
  { secrets: [geminiApiKey], region: 'us-central1' },
  async (req) => {
    if (!req.auth) {
      throw new HttpsError('unauthenticated', 'Please sign in.');
    }
    const { message, history = [], context = {} } = req.data as {
      message: string;
      history?: Array<{ role: 'user' | 'model'; parts: string }>;
      context?: Record<string, unknown>;
    };

    const prompt = SYSTEM_INSTRUCTION + '\n\nUser data:\n' +
      JSON.stringify(context, null, 2);

    const genAI = new GoogleGenerativeAI(geminiApiKey.value());
    const model = genAI.getGenerativeModel({
      model: 'gemini-1.5-flash',
      systemInstruction: prompt,
    });
    const chat = model.startChat({ history });
    const result = await chat.sendMessage(message);
    return {
      reply: result.response.text(),
      modelVersion: 'gemini-1.5-flash',
    };
  }
);
```

The function:
- Validates auth (throws `unauthenticated` if missing).
- Accepts `message` (latest user text), `history` (last 8 turns, Gemini shape), `context` (user data JSON).
- Builds a system prompt with the data appended.
- Calls Gemini 1.5 Flash with the chat history and message.
- Returns `{ reply, modelVersion }`.
- Catches all errors and re-throws as `HttpsError` so the Flutter side gets a structured error.

### New Flutter dependency — `cloud_functions: ^5.1.1`

Added to `pubspec.yaml`. Existing `firebase_core` already provides the init.

### Updated Flutter `ChatService`

Constructor gains an optional `CloudFunctions cloudFunctions` param. Default constructs from the Firebase app instance:

```dart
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
```

The new `send` flow:

```dart
Future<ChatMessage> send(String text) async {
  final trimmed = text.trim();
  final userMsg = ChatMessage(
    id: '', uid: _uid, text: trimmed, fromBot: false,
    createdAt: DateTime.now(),
  );

  ChatMessage? botMsg;
  try {
    botMsg = await _callGemini(trimmed, userMsg);
  } catch (e, st) {
    debugPrint('Gemini call failed, falling back to local engine: $e');
    debugPrintStack(stackTrace: st);
  }
  botMsg ??= ChatEngine.reply(userMsg: userMsg, appState: _appState);

  // Persist both (best-effort, same as before).
  try { await _col.add(userMsg.toMap()); } catch (_) {}
  try { await _col.add(botMsg.toMap()); } catch (_) {}

  return botMsg;
}

Future<ChatMessage> _callGemini(
  String text, ChatMessage userMsg) async {
  final callable = _cf.httpsCallable('chatWithGemini');
  final history = await _buildHistory();
  final context = _buildContext();
  final result = await callable.call({
    'message': text,
    'history': history,
    'context': context,
  });
  final data = (result.data as Map).cast<String, dynamic>();
  return ChatMessage(
    id: '',
    uid: _uid,
    text: (data['reply'] as String?) ?? '',
    fromBot: true,
    createdAt: DateTime.now(),
  );
}
```

History loader: reads the last 8 messages from Firestore (or the in-memory cache if any), maps to Gemini's `{ role, parts }` shape. Drops bot messages with empty text (defensive).

Context builder: builds a JSON object with:
- `logs`: a compact list of `{ date, mode, subMode, distance, carbon }` for the last 14 days.
- `weeklyCarbonKg`: from `AppState.weeklyCarbon`.
- `weeklyTrend`: a 7-element list of recent daily totals (oldest → newest) for sparkline-style context.
- `achievements`: list of `{ title, emoji }` for earned badges.
- `currentTransportMode`: from the most recent log (or null).

### Files

#### New
- `functions/package.json` — Firebase Functions v2 + `@google/generative-ai`.
- `functions/tsconfig.json` — TS config (ES2022 target, strict).
- `functions/src/index.ts` — the function.
- `functions/.gitignore` — `node_modules/`, `.env*`.
- `functions/README.md` — how to set the secret, deploy, and test.
- `test/services/chat_service_gemini_test.dart` — unit tests with a mock callable.

#### Modified
- `pubspec.yaml` — add `cloud_functions: ^5.1.1`.
- `lib/services/chat_service.dart` — extend constructor, add `_callGemini`, refactor `send`.
- `SETUP_FIREBASE.md` — append Cloud Functions section explaining the deploy.

### Out of Scope
- Streaming responses.
- Image / voice input.
- Rate limiting (defer; free tier is enough).
- Reusing Cloud Functions for carbon calc / achievements / scheduled notifications. Those are separate workstreams for later.

## Tests

`test/services/chat_service_gemini_test.dart`:

1. `send` calls the cloud function and uses its reply when it succeeds. (Inject a stub `CloudFunctions` whose `httpsCallable('chatWithGemini').call(...)` returns a fake `HttpsCallableResult`.)
2. `send` falls back to `ChatEngine.reply()` when the cloud function throws.
3. `_buildContext` includes the last 14 days of logs and the weekly trend.
4. `_buildHistory` maps the last 8 in-memory messages to Gemini shape.
5. `send` still persists both user and bot messages to Firestore regardless of which engine answered.

## Verification

1. `D:\flutter\flutter\bin\flutter analyze` — 0 errors, 0 new warnings.
2. `D:\flutter\flutter\bin\flutter test` — 118 + 5 new = 123 pass; 0 fail.
3. **Cloud Function deploy (manual, not in CI):**
   ```bash
   cd functions
   npm install
   firebase functions:secrets:set GEMINI_API_KEY
   # paste your Gemini API key
   cd ..
   firebase deploy --only functions
   ```
4. **On-device smoke**:
   - Open AI Coach tab → send "Hello, what should I focus on?" → reply comes from Gemini (a non-canned, contextual answer).
   - Send a question that requires user data (e.g. "How is my transport doing?") → reply references the user's actual data.
   - Turn off Wi-Fi → send a question → local engine kicks in (silent fallback, no error).
   - Re-enable Wi-Fi → next question routes to Gemini again.
   - Firestore Console → `users/{uid}/chatMessages/` has new docs.

## Open Risks

- **Function cold start**: 3-5s on first call. Acceptable; the existing spinner in `AiCoachScreen` covers it.
- **Cost**: Gemini 1.5 Flash free tier = 15 RPM, 1500 RPD. Per-user app, well within limits. Documented in `functions/README.md`.
- **API key storage**: stored as a Firebase secret. Never embedded in the client.
- **Context size**: 14 days of logs can be large. Mitigated by trimming fields (`{ date, mode, subMode, distance, carbon }` only).
- **History shape**: Gemini's `history` requires `role: 'user' | 'model'` and `parts: [{ text }]`. Code maps correctly; tested in unit tests.

## Self-Review Notes

- **Spec coverage**: function (new file), key handling (secret), Flutter swap (modified ChatService), fallback (try/catch), tests (new file), deploy (manual step + doc).
- **Placeholders**: none.
- **Type consistency**: `ChatService` constructor signature grows by one optional param; the call site in `AiCoachScreen` calls `context.read<ChatService>()` and `chat.send(text)` unchanged.
- **Ambiguity**: the "context" shape is fully specified; "history" maps directly to Gemini's shape.
