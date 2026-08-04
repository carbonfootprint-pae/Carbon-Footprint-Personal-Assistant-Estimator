import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

const String groqApiKey = String.fromEnvironment('GROQ_API_KEY');

/// Direct, dependency-free HTTP client for the Groq Chat Completions
/// API. Free tier: ~30 requests/minute, ~14,400/day for
/// `llama-3.1-8b-instant`. No Firebase Function, no Blaze plan.
///
/// Replace the Firebase Functions call in `ChatService.send` with
/// [GroqClient.complete]. The surface is identical: a single
/// `String? reply` (null on error / timeout).
class GroqClient {
  /// Default endpoint and model. Override in tests.
  static const String defaultEndpoint =
      'https://api.groq.com/openai/v1/chat/completions';
  static const String defaultModel = 'llama-3.1-8b-instant';

  final String endpoint;
  final String model;
  final String apiKey;
  final http.Client _http;

  GroqClient({
    this.endpoint = defaultEndpoint,
    this.model = defaultModel,
    String? apiKey,
    http.Client? client,
  })  : apiKey = apiKey ?? groqApiKey,
        _http = client ?? http.Client();

  /// Sends [messages] to Groq and returns the assistant's reply
  /// text. Returns `null` on any error / non-2xx / timeout so the
  /// caller can fall back to the local engine. Times out after
  /// [timeout] (default 15s).
  Future<String?> complete({
    required List<Map<String, String>> messages,
    double temperature = 0.4,
    int maxTokens = 400,
    Duration timeout = const Duration(seconds: 15),
  }) async {
    // The AI coach remains useful through its local fallback when no optional
    // Groq key was supplied at build time.
    if (apiKey.trim().isEmpty) return null;

    try {
      final body = jsonEncode({
        'model': model,
        'messages': messages,
        'temperature': temperature,
        'max_tokens': maxTokens,
      });
      final resp = await _http
          .post(
            Uri.parse(endpoint),
            headers: {
              'Authorization': 'Bearer $apiKey',
              'Content-Type': 'application/json',
            },
            body: body,
          )
          .timeout(timeout);
      if (resp.statusCode < 200 || resp.statusCode >= 300) {
        debugPrint('Groq HTTP ${resp.statusCode}: ${resp.body}');
        return null;
      }
      final data = jsonDecode(resp.body) as Map<String, dynamic>;
      final choices = data['choices'] as List<dynamic>?;
      if (choices == null || choices.isEmpty) return null;
      final first = choices.first as Map<String, dynamic>;
      final message = first['message'] as Map<String, dynamic>?;
      final content = message?['content'] as String?;
      return content?.trim().isEmpty ?? true ? null : content!.trim();
    } on TimeoutException {
      debugPrint('Groq call timed out');
      return null;
    } catch (e, st) {
      debugPrint('Groq call failed: $e');
      debugPrintStack(stackTrace: st);
      return null;
    }
  }

  void close() => _http.close();
}
