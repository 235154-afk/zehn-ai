import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/chat_message.dart';
import '../providers/chat_provider.dart';
import '../theme/app_theme.dart';

class _Prompt {
  final String title;
  final String subtitle;
  final IconData icon;
  final String prompt;
  final ChatModule module;
  const _Prompt({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.prompt,
    required this.module,
  });
}

class _Category {
  final String label;
  final IconData icon;
  final List<_Prompt> prompts;
  const _Category(
      {required this.label, required this.icon, required this.prompts});
}

const _categories = <_Category>[
  _Category(label: 'Study', icon: Icons.school_rounded, prompts: [
    _Prompt(
      title: 'Explain a concept',
      subtitle: 'Break any topic into simple steps',
      icon: Icons.lightbulb_rounded,
      prompt: 'Explain photosynthesis in simple terms for an FSc student.',
      module: ChatModule.study,
    ),
    _Prompt(
      title: 'Summarize a chapter',
      subtitle: 'Turn long notes into key points',
      icon: Icons.summarize_rounded,
      prompt:
          'Summarize the key points of Newton\'s Laws of Motion for revision.',
      module: ChatModule.study,
    ),
    _Prompt(
      title: 'Make a quiz',
      subtitle: '5 practice questions on any topic',
      icon: Icons.quiz_rounded,
      prompt:
          'Create 5 MCQs with answers on Cell Biology for FSc Part 1.',
      module: ChatModule.study,
    ),
    _Prompt(
      title: 'Solve step-by-step',
      subtitle: 'Math or physics, fully worked out',
      icon: Icons.functions_rounded,
      prompt:
          'Solve this step-by-step: A ball is thrown upward at 20 m/s. Find max height and time to return.',
      module: ChatModule.study,
    ),
  ]),
  _Category(label: 'Career', icon: Icons.work_rounded, prompts: [
    _Prompt(
      title: 'Mock interview',
      subtitle: 'Practice with a realistic AI interviewer',
      icon: Icons.record_voice_over_rounded,
      prompt:
          "Let's start a mock interview. Ask me the first question for a fresh graduate applying for a software engineering internship in Pakistan.",
      module: ChatModule.career,
    ),
    _Prompt(
      title: 'Improve my CV bullet',
      subtitle: 'Turn a task into an achievement',
      icon: Icons.description_rounded,
      prompt:
          'Rewrite this CV bullet to sound more results-focused: "Worked on a Flutter app for university project."',
      module: ChatModule.career,
    ),
    _Prompt(
      title: 'LinkedIn headline',
      subtitle: 'A punchy one-liner for your profile',
      icon: Icons.badge_rounded,
      prompt:
          'Suggest 3 LinkedIn headline options for a BSCS student who freelances in full-stack development and blockchain.',
      module: ChatModule.career,
    ),
    _Prompt(
      title: 'Cover letter draft',
      subtitle: 'Tailored opening paragraph',
      icon: Icons.mail_rounded,
      prompt:
          'Write a short, confident cover letter opening for a Flutter developer internship application.',
      module: ChatModule.career,
    ),
  ]),
  _Category(label: 'Coding', icon: Icons.code_rounded, prompts: [
    _Prompt(
      title: 'Debug my error',
      subtitle: 'Paste an error, get a fix',
      icon: Icons.bug_report_rounded,
      prompt:
          'I\'m getting "RenderFlex overflowed" in Flutter. What usually causes this and how do I fix it?',
      module: ChatModule.coding,
    ),
    _Prompt(
      title: 'Explain this concept',
      subtitle: 'Recursion, async/await, OOP, etc.',
      icon: Icons.psychology_rounded,
      prompt:
          'Explain recursion with a simple Python example a beginner can follow.',
      module: ChatModule.coding,
    ),
    _Prompt(
      title: 'Compare two things',
      subtitle: 'Get a clear side-by-side table',
      icon: Icons.compare_arrows_rounded,
      prompt:
          'Compare REST APIs vs GraphQL in a short table — use cases, pros, cons.',
      module: ChatModule.coding,
    ),
    _Prompt(
      title: 'Code review',
      subtitle: 'Paste code for feedback',
      icon: Icons.rate_review_rounded,
      prompt:
          'Review this function for readability and performance issues (paste your code below).',
      module: ChatModule.coding,
    ),
  ]),
  _Category(label: 'Planning', icon: Icons.event_note_rounded, prompts: [
    _Prompt(
      title: 'Weekly study plan',
      subtitle: 'Balanced schedule across subjects',
      icon: Icons.calendar_month_rounded,
      prompt:
          'Plan my week for FSc Physics + Chemistry + Maths, 2 hours a day, exams in 3 weeks.',
      module: ChatModule.planner,
    ),
    _Prompt(
      title: 'Exam countdown plan',
      subtitle: 'Day-by-day plan before a test',
      icon: Icons.timer_rounded,
      prompt:
          'Create a 5-day countdown study plan before my Blockchain (CS 364) final exam.',
      module: ChatModule.planner,
    ),
    _Prompt(
      title: 'Balance freelancing + studies',
      subtitle: 'Realistic weekly time split',
      icon: Icons.balance_rounded,
      prompt:
          'Help me plan a weekly routine that balances university, a Fiverr freelance gig, and an internship.',
      module: ChatModule.planner,
    ),
  ]),
  _Category(label: 'General', icon: Icons.chat_bubble_rounded, prompts: [
    _Prompt(
      title: 'Explain like I\'m new',
      subtitle: 'Any topic, plain language',
      icon: Icons.auto_awesome_rounded,
      prompt: 'Explain how blockchain works like I\'m completely new to it.',
      module: ChatModule.general,
    ),
    _Prompt(
      title: 'Compare options',
      subtitle: 'Structured pros/cons table',
      icon: Icons.table_chart_rounded,
      prompt:
          'Compare freelancing on Fiverr vs Upwork for a Pakistani student — give me a short table.',
      module: ChatModule.general,
    ),
    _Prompt(
      title: 'Translate / polish text',
      subtitle: 'English, Urdu, or Roman Urdu',
      icon: Icons.translate_rounded,
      prompt: 'Polish this message to sound more professional: (paste text)',
      module: ChatModule.general,
    ),
  ]),
];

class ExploreScreen extends StatefulWidget {
  final ValueChanged<int> onNavigate;
  const ExploreScreen({super.key, required this.onNavigate});

  @override
  State<ExploreScreen> createState() => _ExploreScreenState();
}

class _ExploreScreenState extends State<ExploreScreen> {
  int _activeCategory = 0;

  void _use(_Prompt p) {
    context.read<ChatProvider>().seedPrompt(p.module, p.prompt);
    Navigator.of(context).pop();
    widget.onNavigate(1);
  }

  @override
  Widget build(BuildContext context) {
    final category = _categories[_activeCategory];
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Explore'),
      ),
      body: Column(
        children: [
          SizedBox(
            height: 44,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: _categories.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (context, i) {
                final active = i == _activeCategory;
                final c = _categories[i];
                return ChoiceChip(
                  selected: active,
                  onSelected: (_) => setState(() => _activeCategory = i),
                  showCheckmark: false,
                  avatar: Icon(c.icon,
                      size: 16,
                      color: active ? Colors.white : AppColors.textMuted),
                  label: Text(c.label),
                  labelStyle: TextStyle(
                    color: active ? Colors.white : AppColors.textPrimary,
                    fontWeight: FontWeight.w600,
                    fontSize: 13,
                  ),
                  backgroundColor: AppColors.surface,
                  selectedColor: AppColors.accentStart,
                  side: BorderSide(
                      color: active
                          ? Colors.transparent
                          : AppColors.border),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                );
              },
            ),
          ),
          const SizedBox(height: 12),
          Expanded(
            child: GridView.builder(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
              itemCount: category.prompts.length,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
                childAspectRatio: 0.92,
              ),
              itemBuilder: (context, i) {
                final p = category.prompts[i];
                return Material(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(18),
                  child: InkWell(
                    onTap: () => _use(p),
                    borderRadius: BorderRadius.circular(18),
                    child: Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              gradient: AppColors.accentGradient,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Icon(p.icon, color: Colors.white, size: 20),
                          ),
                          const Spacer(),
                          Text(
                            p.title,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: AppColors.textPrimary,
                              fontWeight: FontWeight.w700,
                              fontSize: 14.5,
                              height: 1.2,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            p.subtitle,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: AppColors.textMuted,
                              fontSize: 12,
                              height: 1.25,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
