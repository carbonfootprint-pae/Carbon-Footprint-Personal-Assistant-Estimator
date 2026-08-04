# Sub-project 5 — AI Coach (Local-Rule Engine) — Design

## Context

The user wants an in-app AI assistant that helps them understand their carbon footprint, get personalized recommendations, and learn sustainable habits. The full vision (Gemini-backed, streaming, etc.) is **sub-project 6**. This sub-project delivers a working chat UI with a local rule engine that handles the three example flows from the spec:

1. **Keyword tips** — "How can I reduce transportation emissions?" → curated reply.
2. **Personalized recommendations** — reads `AppState.logs` and produces a top-3 list.
3. **Footprint explanation** — reads `AppState.weeklyCarbon` and explains the biggest contributor.

The chat lives in a new 5th tab "AI Coach" in `MainShell`. Messages persist to Firestore `users/{uid}/chatMessages/{msgId}`.

This is the 5th in the user's decomposition chain. Sub-projects 1-4 were Navigation/Firestore restructure, Cloud Functions, FCM, and Storage. The Gemini integration will be sub-project 6.

## Decisions (from user)

- **Scope:** Both sub-projects 5 and 6 in sequence, with a stop after each. Sub-project 5 is local; sub-project 6 swaps the engine for Gemini.
- **Location:** 5th tab in `MainShell` ("AI Coach"). Bottom nav becomes Dashboard / Daily Log / Extra Inputs / Progress / AI Coach.
- **Engine scope:** Handles all 3 example flows. Hardcoded reply strings. NOT an LLM.

## Architecture

### Data model — `ChatMessage`

```dart
class ChatMessage {
  final String id;        // Firestore doc id
  final String uid;       // owner (denormalized for queries)
  final String text;
  final bool fromBot;     // false = user, true = bot
  final DateTime createdAt;
  // toMap / fromMap
}
```

### Firestore schema

```
users/{uid}/chatMessages/{msgId}
  uid: string
  text: string
  fromBot: bool
  createdAt: timestamp
```

Read: last 50 by `createdAt desc` for the chat screen.
Write: one doc per message; both the user message and the bot reply are persisted.
No cross-user query; no composite index needed.

### Service — `ChatService`

```dart
class ChatService {
  ChatService({required FirebaseFirestore fs, required AppState appState, required String uid});
  Future<List<ChatMessage>> loadHistory({int limit = 50});
  Future<ChatMessage> send(String text);  // persists user msg, replies, persists bot msg, returns bot
}
```

All Firestore I/O lives here so the UI is dumb.

### Local engine — `ChatEngine` (private to `chat_service.dart`)

Single function `ChatMessage reply({required ChatMessage userMsg, required AppState appState})`. Pure function — no I/O. Picks a reply in this order:

1. **Personalized intent** — if the user message contains any of `['improve', 'tips for me', 'for me', 'my habits', 'suggest']`, build a `PersonalizedReply(appState)`. Reads `AppState.logs` and the `carbonFrom*` percentages; surfaces the top 3 sources (transport, diet, energy, flights) by `*Percent`. Renders a reply like:

   > "Based on your last few weeks, your top 3 sources of emissions are:
   > 1. Transport (52% of your footprint) — you used Petrol Car (AC On) for 240 km last week.
   > 2. Diet (30%) — your meat-heavy meals contribute the most here.
   > 3. Energy (15%) — your monthly electricity could be reviewed."

2. **Footprint intent** — if the message contains `['why', 'high', 'footprint', 'explain']` AND the user is in personalized mode (i.e. has logs), build a `FootprintReply(appState)`. Identifies the largest `*Percent` source, reports the weekly total, and suggests the matching top-3 swaps.

3. **Keyword tips** — case-insensitive match against a small map:
   - `transport|car|bus|ride` → transport tips
   - `food|eat|meal|diet|meat` → food tips
   - `energy|electricity|power|kwh` → energy tips
   - `flight|fly|plane|airline` → flight tips
   - `reduce|lower|less|save|cut` → generic reduction tips
   - First match wins.

4. **Fallback** — "I can help with transport, food, energy, flights, and footprint questions. Try asking me how to reduce your transport emissions, or ask what you can improve based on your data."

### UI — `AiCoachScreen`

`StatefulWidget` with:
- `ListView.builder` of message bubbles, reverse: true (newest at bottom).
- Each bubble: `Container` with rounded corners, padding 12/14, max-width 75% of screen.
  - User: `AppColors.primary` background, white text, right-aligned.
  - Bot: `AppColors.white` background, dark text, left-aligned, with a small "🤖" avatar.
- Input row at the bottom: `TextField` (multiline = true, maxLines 4) + "Send" `IconButton`. Disabled when empty.
- On send: optimistic insert of the user bubble, then `await ChatService.send(text)`, then insert the bot reply.
- Scroll to bottom on new messages.
- Empty state: "Hi! I'm your AI Coach. Ask me anything about your carbon footprint." Bot avatar centered, 64px.

### MainShell change

- `_screens` list gets a 5th entry: `AiCoachScreen()`.
- New `_NavItem('AI Coach', Icons.chat_bubble_outline, 4)`.
- Default `_tab` stays at 1 (Daily Log). User taps the new tab to enter.
- No other changes.

### Files added
- `lib/models/chat_message.dart` (~60 lines).
- `lib/services/chat_service.dart` (~200 lines; includes private `ChatEngine`).
- `lib/screens/ai_coach_screen.dart` (~250 lines).
- `test/services/chat_engine_test.dart` (~150 lines).
- `test/widgets/ai_coach_screen_test.dart` (~120 lines; mount + send + scroll).

### Files modified
- `lib/screens/main_shell.dart` — 5th tab in `_screens` + new `_NavItem`.
- `SETUP_FIREBASE.md` — new `chatMessages` rule block.

### Out of Scope (deferred to sub-project 6)
- Gemini API call.
- Streaming responses.
- User feedback on replies.
- Voice / image input.
- Cross-user chat history queries.
- Per-message metadata beyond `uid / text / fromBot / createdAt`.

## Tests

`test/services/chat_engine_test.dart` — at least 6 tests:

1. "How can I reduce transportation emissions?" → transport tips.
2. "food" → food tips.
3. "tips for me" with a log state showing PetrolAcOn 240 km last week → personalized reply mentions carpool / bus.
4. "Why is my footprint high?" with a log state dominated by transport → reply references transport as top contributor.
5. "What is the meaning of life" → fallback reply.
6. Empty message → fallback reply.

`test/widgets/ai_coach_screen_test.dart`:
- Renders the empty state.
- Tap send → user bubble appears + bot bubble appears.
- Sending an empty string does nothing.

## Verification

1. `D:\flutter\flutter\bin\flutter analyze` — 0 errors, 0 new warnings.
2. `D:\flutter\flutter\bin\flutter test` — all tests pass.
3. **On-device smoke**:
   - Sign in. Open AI Coach tab. Empty state.
   - Send "How can I reduce transport emissions?" → bot reply with transport tips.
   - Send "tips for me" → bot reply personalized to the user's logs.
   - Sign out → back in → chat history loads.
   - Firestore Console → `users/{uid}/chatMessages/` has 4 docs (2 user + 2 bot).

## Open Risks

- The 5th tab crams the bottom nav. Acceptable; Material 3 nav scales to 5 items.
- Local reply strings are hardcoded. Sub-project 6 will replace `ChatEngine` internals; UI unchanged.
- The chat screen needs a `TextField` that grows with content. `maxLines: 4` is enough.
