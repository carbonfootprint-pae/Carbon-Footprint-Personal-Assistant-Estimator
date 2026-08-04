import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import '../models/app_state.dart';
import '../models/chat_message.dart';
import 'groq_client.dart';

/// Pure reply logic. Used as the offline / failure fallback for
/// [ChatService] when the Groq API call fails or times out. The
/// public surface ([ChatService.send]) stays the same so no UI
/// changes are required.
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

/// Persists the user's [text], calls Groq first, falls back to the
/// local engine on any failure or empty reply. Persists both
/// messages to Firestore. Returns the bot's reply.
class ChatService {
  final FirebaseFirestore _fs;
  final AppState _appState;
  final String _uid;
  String get uid => _uid;
  final GroqClient? _groq;

  ChatService({
    required FirebaseFirestore firestore,
    required AppState appState,
    required String uid,
    GroqClient? groqClient,
  })  : _fs = firestore,
        _appState = appState,
        _uid = uid,
        _groq = groqClient;

  /// Test-only factory: skip Groq initialisation by passing
  /// null. Tests inject a stub via [groqClient] on the returned
  /// instance via subclass.
  @visibleForTesting
  factory ChatService.forTesting({
    required FirebaseFirestore firestore,
    required AppState appState,
    required String uid,
  }) {
    return _ForTestingChatService(
      firestore: firestore,
      appState: appState,
      uid: uid,
    );
  }

  /// Exposed (not `private`) so the test subclass in
  /// `chat_service_test.dart` can override it.
  @visibleForTesting
  GroqClient getClient() => _groq ?? GroqClient();

  CollectionReference<Map<String, dynamic>> get _col =>
      _fs.collection('users').doc(_uid).collection('chatMessages');

  Future<List<ChatMessage>> loadHistory({int limit = 50}) async {
    try {
      final snap = await _col
          .orderBy('createdAt', descending: true)
          .limit(limit)
          .get()
          .timeout(const Duration(seconds: 5));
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

  /// Persists the user's [text], tries Groq, falls back to the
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
      botMsg = await _callGroq(trimmed).timeout(const Duration(seconds: 8));
    } on TimeoutException catch (e, st) {
      debugPrint('Groq call timed out, falling back to local engine');
      debugPrintStack(stackTrace: st);
      botMsg = ChatEngine.reply(userMsg: userMsg, appState: _appState);
    } catch (e, st) {
      debugPrint('Groq call failed, falling back to local engine: $e');
      debugPrintStack(stackTrace: st);
      botMsg = ChatEngine.reply(userMsg: userMsg, appState: _appState);
    }
    if (botMsg.text.isEmpty) {
      // Treat empty Groq reply as failure.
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

  Future<ChatMessage> _callGroq(String text) async {
    final messages = await _buildMessages(text);
    final context = buildContext(_appState);
    final systemPrompt =
        'You are a friendly, practical carbon-footprint coach for a personal-tracker app. '
        'Be concise (max 120 words). When the user data shows a clear hotspot, name the '
        'specific source and suggest a concrete swap. Use the units in the app: kg CO2. '
        'Never invent numbers from the data. If asked something outside sustainability, '
        'gently redirect.\n\nUser data:\n${context.toString()}';
    final reply = await getClient().complete(
      messages: [
        {'role': 'system', 'content': systemPrompt},
        ...messages,
      ],
    );
    return ChatMessage(
      id: '',
      uid: _uid,
      text: reply ?? '',
      fromBot: true,
      createdAt: DateTime.now(),
    );
  }

  /// Reads the last 8 messages and maps them into the chat
  /// history shape: `{ role: 'user' | 'assistant', content: <text> }`.
  Future<List<Map<String, String>>> _buildMessages(String newUserText) async {
    final out = <Map<String, String>>[
      {'role': 'user', 'content': newUserText},
    ];
    try {
      final snap = await _col
          .orderBy('createdAt', descending: true)
          .limit(8)
          .get();
      final docs = snap.docs.reversed.toList();
      for (final d in docs) {
        final m = d.data();
        final text = (m['text'] as String?) ?? '';
        if (text.isEmpty) continue;
        out.insert(
          0,
          {
            'role': (m['fromBot'] as bool? ?? false) ? 'assistant' : 'user',
            'content': text,
          },
        );
      }
    } catch (e, st) {
      debugPrint('Could not build chat history: $e');
      debugPrintStack(stackTrace: st);
    }
    return out;
  }

  /// Builds a compact, JSON-serializable context object that the
  /// Groq system prompt will append to its instructions. Public +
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

/// Private subclass for unit tests. Always returns the same dummy
/// stub from [getClient]; the test sets a real one before
/// calling [ChatService.send].
class _ForTestingChatService extends ChatService {
  _ForTestingChatService({
    required super.firestore,
    required super.appState,
    required super.uid,
  });

  GroqClient? stubClient;

  @override
  GroqClient getClient() => stubClient ?? _ThrowingGroqClient();
}

class _ThrowingGroqClient extends GroqClient {
  _ThrowingGroqClient() : super();

  @override
  Future<String?> complete({
    required List<Map<String, String>> messages,
    double temperature = 0.4,
    int maxTokens = 400,
    Duration timeout = const Duration(seconds: 15),
  }) async {
    throw StateError(
      'No stub GroqClient set. Test forgot to assign stubClient.',
    );
  }
}
