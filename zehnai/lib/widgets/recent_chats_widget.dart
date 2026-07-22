import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/chat_message.dart';
import '../models/chat_session.dart';
import '../providers/chat_provider.dart';
import '../theme/app_theme.dart';

IconData _iconFor(ChatModule m) {
  switch (m) {
    case ChatModule.general:
      return Icons.chat_bubble_rounded;
    case ChatModule.study:
      return Icons.school_rounded;
    case ChatModule.career:
      return Icons.work_rounded;
    case ChatModule.coding:
      return Icons.code_rounded;
    case ChatModule.planner:
      return Icons.event_note_rounded;
  }
}

Color _colorFor(ChatModule m) {
  switch (m) {
    case ChatModule.general:
      return const Color(0xFF6EC6FF);
    case ChatModule.study:
      return const Color(0xFFFFB067);
    case ChatModule.career:
      return const Color(0xFFB39DFF);
    case ChatModule.coding:
      return const Color(0xFFFFC978);
    case ChatModule.planner:
      return const Color(0xFF7BE0AD);
  }
}

String _timeAgo(DateTime dt) {
  final diff = DateTime.now().difference(dt);
  if (diff.inMinutes < 1) return 'just now';
  if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
  if (diff.inHours < 24) return '${diff.inHours}h ago';
  if (diff.inDays < 7) return '${diff.inDays}d ago';
  return '${dt.day}/${dt.month}/${dt.year}';
}

class RecentChatsWidget extends StatelessWidget {
  final ValueChanged<int> onNavigate;
  const RecentChatsWidget({super.key, required this.onNavigate});

  @override
  Widget build(BuildContext context) {
    final sessions = context.watch<ChatProvider>().recentSessions;
    if (sessions.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Recent chats',
            style: TextStyle(
                color: AppColors.textPrimary,
                fontSize: 15,
                fontWeight: FontWeight.w700)),
        const SizedBox(height: 12),
        for (final session in sessions.take(5)) ...[
          _RecentChatTile(
            session: session,
            onTap: () {
              context.read<ChatProvider>().resumeSession(session);
              onNavigate(1);
            },
          ),
          const SizedBox(height: 10),
        ],
      ],
    );
  }
}

class _RecentChatTile extends StatelessWidget {
  final ChatSession session;
  final VoidCallback onTap;
  const _RecentChatTile({required this.session, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final tint = _colorFor(session.module);
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: tint.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(_iconFor(session.module), color: tint, size: 18),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(session.module.label,
                            style: const TextStyle(
                                color: AppColors.textPrimary,
                                fontSize: 13,
                                fontWeight: FontWeight.w700)),
                        const SizedBox(width: 8),
                        Text(_timeAgo(session.lastUpdated),
                            style: const TextStyle(
                                color: AppColors.textMuted, fontSize: 11)),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      session.preview,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          color: AppColors.textMuted, fontSize: 12.5),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right_rounded,
                  color: AppColors.textMuted, size: 20),
            ],
          ),
        ),
      ),
    );
  }
}
