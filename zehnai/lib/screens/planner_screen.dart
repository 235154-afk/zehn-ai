import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/chat_message.dart';
import '../providers/chat_provider.dart';
import '../theme/app_theme.dart';

class PlannerScreen extends StatelessWidget {
  final ValueChanged<int> onNavigate;
  const PlannerScreen({super.key, required this.onNavigate});

  static const _prompts = [
    (
      Icons.today_rounded,
      Color(0xFF7BE0AD),
      'Plan today',
      'Give me a focused study plan for today',
      "Build me a detailed hour-by-hour study plan for today as a Markdown table. Ask me only what you strictly need. Assume I'm an FSc student in Pakistan unless I say otherwise.",
    ),
    (
      Icons.event_available_rounded,
      Color(0xFFFFB067),
      'Exam prep timeline',
      'Build a schedule leading up to my exam',
      "Create a weekly exam-prep timeline for my upcoming exams as a Markdown table. Ask me the exam date, subjects, and hours available per day, then produce the plan.",
    ),
    (
      Icons.checklist_rounded,
      Color(0xFF6EC6FF),
      'Prioritize my tasks',
      'Turn my to-do list into a ranked plan',
      "Help me prioritize my tasks. Ask me to paste my task list, then output a prioritized Markdown checklist with reasoning and time estimates.",
    ),
    (
      Icons.psychology_rounded,
      Color(0xFFB39DFF),
      'Weekly study routine',
      'Balanced routine across all subjects',
      "Design a balanced weekly study routine for me across all my subjects, with breaks and revision blocks. Present it as a Markdown table by day and time.",
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Daily planner',
              style: TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 22,
                  fontWeight: FontWeight.w800)),
          const SizedBox(height: 4),
          const Text('AI-built study schedules and priorities',
              style: TextStyle(color: AppColors.textMuted)),
          const SizedBox(height: 20),
          for (final p in _prompts) ...[
            _PlannerCard(
              icon: p.$1,
              tint: p.$2,
              title: p.$3,
              subtitle: p.$4,
              onTap: () {
                context.read<ChatProvider>().seedPrompt(ChatModule.planner, p.$5);
                onNavigate(1);
              },
            ),
            const SizedBox(height: 12),
          ],
        ],
      ),
    );
  }
}

class _PlannerCard extends StatelessWidget {
  final IconData icon;
  final Color tint;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  const _PlannerCard({
    required this.icon,
    required this.tint,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: tint.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: tint),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title,
                        style: const TextStyle(
                            color: AppColors.textPrimary,
                            fontSize: 15,
                            fontWeight: FontWeight.w700)),
                    const SizedBox(height: 2),
                    Text(subtitle,
                        style: const TextStyle(
                            color: AppColors.textMuted, fontSize: 12.5)),
                  ],
                ),
              ),
              const Icon(Icons.arrow_forward_rounded,
                  color: AppColors.accentStart, size: 20),
            ],
          ),
        ),
      ),
    );
  }
}
