import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

/// Wraps Groq (OpenAI-compatible chat completions endpoint) as the default
/// provider, with an optional fallback to Google's Gemini API for requests
/// that carry a large attachment (a long PDF/DOCX or an image) — Gemini's
/// much bigger context window means those requests don't hit the same
/// per-minute token ceiling that was causing Groq's 413 "Request too large"
/// errors.
///
/// Kept the class name `GeminiService` so no other file in the app needs to
/// change — only the implementation moved from Gemini-only to Groq-first.
class GeminiService {
  GeminiService._();
  static final GeminiService instance = GeminiService._();

  // ---- Groq (default provider) -------------------------------------------

  static const String _groqApiKey =
      String.fromEnvironment('GROQ_API_KEY', defaultValue: '');

  // llama-3.3-70b-versatile was deprecated by Groq (announced June 2026).
  // openai/gpt-oss-120b is the recommended text-only replacement.
  static const String _groqModel = 'openai/gpt-oss-120b';

  // Current Groq vision-capable model (text + image input). Groq's
  // multimodal lineup changes fairly often — if this stops working, check
  // https://console.groq.com/docs/vision for the current model id.
  static const String _groqVisionModel = 'qwen/qwen3.6-27b';

  static const String _groqEndpoint =
      'https://api.groq.com/openai/v1/chat/completions';

  // ---- Gemini (large-attachment fallback, optional) ----------------------

  static const String _geminiApiKey =
      String.fromEnvironment('GEMINI_API_KEY', defaultValue: '');
  static const String _geminiModel = 'gemini-2.5-flash';
  static const String _geminiEndpoint =
      'https://generativelanguage.googleapis.com/v1beta/models/$_geminiModel:generateContent';

  bool get isConfigured => _groqApiKey.isNotEmpty;
  bool get _geminiConfigured => _geminiApiKey.isNotEmpty;

  /// A message counts as "large" if it's the kind of thing that used to
  /// blow past Groq's TPM limit — a long attached document. Keeps this
  /// threshold in one place instead of scattering magic numbers around.
  static const int _largeMessageCharThreshold = 4000;

  /// One-shot generation (no history).
  Future<String> generate({
    required String systemPrompt,
    required String userPrompt,
  }) async {
    if (!isConfigured) return _missingKeyMessage();
    return _callGroq([
      {'role': 'system', 'content': systemPrompt},
      {'role': 'user', 'content': userPrompt},
    ]);
  }

  /// Multi-turn generation from a list of (role, text) pairs.
  /// Roles: 'user' or 'model' (mapped to Groq's 'assistant').
  ///
  /// When [imageBytes] is provided, the LAST user turn in [history] is sent
  /// as a multimodal message (text + image). If a Gemini key is configured
  /// and this request carries an image or a long attached document, it's
  /// routed to Gemini instead of Groq to avoid the small-context 413s.
  Future<String> chat({
    required String systemPrompt,
    required List<({String role, String text})> history,
    List<int>? imageBytes,
    String? imageMimeType,
  }) async {
    if (!isConfigured) return _missingKeyMessage();
    if (history.isEmpty) return "I didn't receive a message to respond to.";

    final hasImage = imageBytes != null && imageBytes.isNotEmpty;
    final hasLargeDoc =
        history.any((m) => m.text.length > _largeMessageCharThreshold);

    if ((hasImage || hasLargeDoc) && _geminiConfigured) {
      final result = await _callGemini(
        systemPrompt: systemPrompt,
        history: history,
        imageBytes: imageBytes,
        imageMimeType: imageMimeType,
      );
      if (result != null) return result;
      // Fall through to Groq if Gemini itself failed for some reason.
    }

    return _chatViaGroq(
      systemPrompt: systemPrompt,
      history: history,
      imageBytes: imageBytes,
      imageMimeType: imageMimeType,
    );
  }

  // ---- Groq path -----------------------------------------------------------

  Future<String> _chatViaGroq({
    required String systemPrompt,
    required List<({String role, String text})> history,
    List<int>? imageBytes,
    String? imageMimeType,
  }) async {
    final useVision = imageBytes != null && imageBytes.isNotEmpty;
    final messages = _buildGroqMessages(
      systemPrompt: systemPrompt,
      history: history,
      imageBytes: imageBytes,
      imageMimeType: imageMimeType,
    );
    return _callGroq(messages, model: useVision ? _groqVisionModel : _groqModel);
  }

  List<Map<String, dynamic>> _buildGroqMessages({
    required String systemPrompt,
    required List<({String role, String text})> history,
    List<int>? imageBytes,
    String? imageMimeType,
  }) {
    final useVision = imageBytes != null && imageBytes.isNotEmpty;
    final messages = <Map<String, dynamic>>[
      {'role': 'system', 'content': systemPrompt},
    ];

    for (var i = 0; i < history.length; i++) {
      final m = history[i];
      final role = m.role == 'model' ? 'assistant' : 'user';
      final isLast = i == history.length - 1;

      if (useVision && isLast && role == 'user') {
        final b64 = base64Encode(imageBytes);
        final mime = imageMimeType ?? 'image/jpeg';
        messages.add({
          'role': 'user',
          'content': [
            {'type': 'text', 'text': m.text},
            {
              'type': 'image_url',
              'image_url': {'url': 'data:$mime;base64,$b64'},
            },
          ],
        });
      } else {
        messages.add({'role': role, 'content': m.text});
      }
    }
    return messages;
  }

  /// Posts to Groq. On a 413 ("Request too large"), retries ONCE with a
  /// much smaller payload — only the system prompt plus the newest message,
  /// itself cut to half its length — before giving up with a friendly
  /// message instead of surfacing the raw JSON error.
  Future<String> _callGroq(List<Map<String, dynamic>> messages,
      {String model = _groqModel}) async {
    final res = await _postToGroq(messages, model);
    if (res == null) return _friendlyError('network error');

    if (res.statusCode == 200) {
      return _extractGroqText(res.body);
    }

    if (res.statusCode == 413) {
      final retryMessages = _shrinkForRetry(messages);
      final retryRes = await _postToGroq(retryMessages, model);
      if (retryRes != null && retryRes.statusCode == 200) {
        return _extractGroqText(retryRes.body);
      }
      return "This file is too large to process right now. Try a smaller "
          "image or a shorter PDF section.";
    }

    return _friendlyHttpError(res.statusCode, res.body);
  }

  /// Drops every message except the system prompt (if present) and the
  /// newest turn, and truncates that turn's text to half its length. Used
  /// as the one-shot fallback when Groq rejects a request as too large.
  List<Map<String, dynamic>> _shrinkForRetry(
      List<Map<String, dynamic>> messages) {
    if (messages.isEmpty) return messages;
    final system =
        messages.where((m) => m['role'] == 'system').toList();
    final rest = messages.where((m) => m['role'] != 'system').toList();
    if (rest.isEmpty) return messages;

    final last = Map<String, dynamic>.from(rest.last);
    final content = last['content'];
    if (content is String && content.length > 200) {
      last['content'] = content.substring(0, content.length ~/ 2) +
          '\n\n…(trimmed to fit)';
    }
    return [...system, last];
  }

  Future<http.Response?> _postToGroq(
      List<Map<String, dynamic>> messages, String model) async {
    try {
      return await http
          .post(
            Uri.parse(_groqEndpoint),
            headers: {
              'Authorization': 'Bearer $_groqApiKey',
              'Content-Type': 'application/json',
            },
            body: jsonEncode({
              'model': model,
              'messages': messages,
              'temperature': 0.7,
              'max_tokens': 2048,
            }),
          )
          .timeout(const Duration(seconds: 30));
    } catch (e) {
      return null;
    }
  }

  String _extractGroqText(String body) {
    try {
      final data = jsonDecode(body) as Map<String, dynamic>;
      final choices = data['choices'] as List?;
      final text = choices != null && choices.isNotEmpty
          ? (choices[0]['message']?['content'] as String?)?.trim()
          : null;
      return (text == null || text.isEmpty)
          ? "I couldn't generate a response. Please try rephrasing."
          : text;
    } catch (e) {
      return _friendlyError(e);
    }
  }

  // ---- Gemini path (large-attachment fallback) -----------------------------

  /// Returns null (instead of a friendly-error string) on failure, so the
  /// caller can fall back to Groq rather than showing a dead end.
  Future<String?> _callGemini({
    required String systemPrompt,
    required List<({String role, String text})> history,
    List<int>? imageBytes,
    String? imageMimeType,
  }) async {
    try {
      final contents = <Map<String, dynamic>>[];
      for (var i = 0; i < history.length; i++) {
        final m = history[i];
        final role = m.role == 'model' ? 'model' : 'user';
        final isLast = i == history.length - 1;
        final parts = <Map<String, dynamic>>[
          {'text': m.text},
        ];
        if (isLast && role == 'user' && imageBytes != null && imageBytes.isNotEmpty) {
          parts.add({
            'inline_data': {
              'mime_type': imageMimeType ?? 'image/jpeg',
              'data': base64Encode(imageBytes),
            },
          });
        }
        contents.add({'role': role, 'parts': parts});
      }

      final res = await http
          .post(
            Uri.parse(_geminiEndpoint),
            headers: {
              'x-goog-api-key': _geminiApiKey,
              'Content-Type': 'application/json',
            },
            body: jsonEncode({
              'system_instruction': {
                'parts': [
                  {'text': systemPrompt}
                ],
              },
              'contents': contents,
            }),
          )
          .timeout(const Duration(seconds: 30));

      if (res.statusCode != 200) return null;

      final data = jsonDecode(res.body) as Map<String, dynamic>;
      final candidates = data['candidates'] as List?;
      if (candidates == null || candidates.isEmpty) return null;
      final content = candidates[0]['content'];
      final parts = content?['parts'] as List?;
      if (parts == null || parts.isEmpty) return null;
      final text = (parts[0]['text'] as String?)?.trim();
      return (text == null || text.isEmpty) ? null : text;
    } catch (e) {
      return null;
    }
  }

  // ---- Shared error formatting ----------------------------------------------

  String _missingKeyMessage() {
    return "**Setup needed** — no Groq API key was provided.\n\n"
        "Run the app with:\n\n"
        "```\nflutter run --dart-define=GROQ_API_KEY=your_key_here\n```\n\n"
        "Get a free key at https://console.groq.com/keys";
  }

  String _friendlyHttpError(int statusCode, String body) {
    if (statusCode == 401) {
      return "**Invalid API key.** Double-check the key you passed via --dart-define=GROQ_API_KEY.";
    }
    if (statusCode == 413) {
      return "This file is too large to process right now. Try a smaller "
          "image or a shorter PDF section.";
    }
    if (statusCode == 429) {
      return "**Rate limit reached.** Please wait a moment and try again.";
    }
    if (statusCode >= 500) {
      return "Groq's servers had an issue. Please try again in a moment.";
    }
    return "Something went wrong contacting Groq (HTTP $statusCode).\n\n_${body.length > 300 ? body.substring(0, 300) : body}_";
  }

  String _friendlyError(Object e) {
    final msg = e.toString().toLowerCase();
    if (e is SocketException ||
        msg.contains('failed host lookup') ||
        msg.contains('socket')) {
      return "**No internet connection.** Please check your network and try again.";
    }
    if (e is TimeoutException || msg.contains('timeout')) {
      return "**Request timed out.** Please try again.";
    }
    return "Something went wrong while contacting Groq. Please try again.\n\n_${e.toString()}_";
  }
}
