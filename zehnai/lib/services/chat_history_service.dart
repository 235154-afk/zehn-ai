import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/chat_session.dart';

/// Persists a rolling list of recent chat sessions (max 5) to local
/// device storage via SharedPreferences. No data leaves the device.
class ChatHistoryService {
  ChatHistoryService._();
  static final ChatHistoryService instance = ChatHistoryService._();

  static const _key = 'zehnai_recent_sessions';
  static const _maxSessions = 5;

  Future<List<ChatSession>> loadSessions() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_key);
      if (raw == null || raw.isEmpty) return [];
      final list = jsonDecode(raw) as List;
      return list
          .map((e) => ChatSession.fromJson(e as Map<String, dynamic>))
          .toList();
    } catch (_) {
      // Corrupt or missing data should never crash the app.
      return [];
    }
  }

  /// Saves/updates a session snapshot. Existing sessions with the same id
  /// are replaced; the list is capped at [_maxSessions], most recent first.
  Future<void> upsertSession(ChatSession session) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final sessions = await loadSessions();
      sessions.removeWhere((s) => s.id == session.id);
      sessions.insert(0, session);
      final capped = sessions.take(_maxSessions).toList();
      final raw = jsonEncode(capped.map((s) => s.toJson()).toList());
      await prefs.setString(_key, raw);
    } catch (_) {
      // Best-effort persistence — a save failure shouldn't crash the chat.
    }
  }

  Future<void> clearAll() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_key);
    } catch (_) {}
  }
}
