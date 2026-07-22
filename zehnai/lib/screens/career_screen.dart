import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/chat_message.dart';
import '../providers/chat_provider.dart';
import '../theme/app_theme.dart';
import 'resume_builder_screen.dart';

class CareerScreen extends StatelessWidget {
  final ValueChanged<int> onNavigate;
  const CareerScreen({super.key, required this.onNavigate});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: const [
                Text('Career tools',
                    style: TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 22,
                        fontWeight: FontWeight.w800)),
                SizedBox(height: 4),
                Text('Resumes, interviews, and career advice',
                    style: TextStyle(color: AppColors.textMuted)),
              ],
            ),
          ),
          const SizedBox(height: 14),
          const TabBar(
            labelColor: AppColors.accentStart,
            unselectedLabelColor: AppColors.textMuted,
            indicatorColor: AppColors.accentStart,
            tabs: [
              Tab(text: 'Resume builder'),
              Tab(text: 'Mock interview'),
            ],
          ),
          Expanded(
            child: TabBarView(
              children: [
                const SingleChildScrollView(
                  padding: EdgeInsets.all(20),
                  child: ResumeBuilderBody(),
                ),
                _MockInterviewTab(onNavigate: onNavigate),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MockInterviewTab extends StatelessWidget {
  final ValueChanged<int> onNavigate;
  const _MockInterviewTab({required this.onNavigate});

  static const _types = [
    (
      Icons.record_voice_over_rounded,
      Color(0xFFFF9AA2),
      'Behavioral',
      'STAR-style questions about teamwork, conflict, and growth',
      "Let's start a behavioral mock interview. Ask me one STAR-style behavioral "
          "question at a time (teamwork, conflict, leadership, failure). Wait for my "
          "answer, then give brief feedback before asking the next question.",
    ),
    (
      Icons.code_rounded,
      Color(0xFF6EC6FF),
      'Technical',
      'Role-specific technical questions with follow-ups',
      "Let's start a technical mock interview for a software engineering internship "
          "in Pakistan. Ask me one technical question at a time, wait for my answer, "
          "then give feedback and a slightly harder follow-up.",
    ),
    (
      Icons.forum_rounded,
      Color(0xFF7BE0AD),
      'HR / General',
      'Intro, strengths, salary expectations, culture fit',
      "Let's start an HR/general mock interview. Ask me common HR questions one at a "
          "time — tell me about yourself, strengths/weaknesses, why this company, "
          "salary expectations — and give short feedback after each answer.",
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Pick an interview type',
              style: TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 14,
                  fontWeight: FontWeight.w700)),
          const SizedBox(height: 4),
          const Text(
              'Opens the Chat tab in Career mode with a live AI interviewer',
              style: TextStyle(color: AppColors.textMuted, fontSize: 12.5)),
          const SizedBox(height: 16),
          for (final t in _types) ...[
            _InterviewTypeCard(
              icon: t.$1,
              tint: t.$2,
              title: t.$3,
              subtitle: t.$4,
              onTap: () {
                context.read<ChatProvider>().seedPrompt(ChatModule.career, t.$5);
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

class _InterviewTypeCard extends StatelessWidget {
  final IconData icon;
  final Color tint;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  const _InterviewTypeCard({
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
