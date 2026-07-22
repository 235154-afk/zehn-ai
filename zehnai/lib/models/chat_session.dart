import 'chat_message.dart';
import 'search_result.dart';

/// A saved snapshot of a conversation, used for the "Recent chats" list
/// on the Home screen and for resuming a past conversation.
class ChatSession {
  final String id;
  final ChatModule module;
  final List<ChatMessage> messages;
  final DateTime lastUpdated;

  ChatSession({
    required this.id,
    required this.module,
    required this.messages,
    required this.lastUpdated,
  });

  /// Short preview text shown in the recent-chats list — the last message.
  String get preview {
    if (messages.isEmpty) return '';
    return messages.last.text.replaceAll('\n', ' ').trim();
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'module': module.name,
        'lastUpdated': lastUpdated.toIso8601String(),
        'messages': messages
            .map((m) => {
                  'role': m.role.name,
                  'text': m.text,
                  'timestamp': m.timestamp.toIso8601String(),
                  if (m.sources != null && m.sources!.isNotEmpty)
                    'sources': m.sources!.map((s) => s.toJson()).toList(),
                })
            .toList(),
      };

  factory ChatSession.fromJson(Map<String, dynamic> json) {
    return ChatSession(
      id: json['id'] as String,
      module: ChatModule.values.firstWhere(
        (m) => m.name == json['module'],
        orElse: () => ChatModule.general,
      ),
      lastUpdated: DateTime.parse(json['lastUpdated'] as String),
      messages: (json['messages'] as List)
          .map((m) => ChatMessage(
                role: (m['role'] == 'user')
                    ? MessageRole.user
                    : MessageRole.ai,
                text: m['text'] as String,
                timestamp: DateTime.parse(m['timestamp'] as String),
                sources: (m['sources'] as List?)
                    ?.map((s) => SearchResult.fromJson(s as Map<String, dynamic>))
                    .toList(),
              ))
          .toList(),
    );
  }
}
