import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/chat_message.dart';
import '../providers/chat_provider.dart';
import '../services/prefs_service.dart';
import '../theme/app_theme.dart';
import '../widgets/brand_mark.dart';
import '../widgets/compose_bar.dart';
import '../widgets/hero_background.dart';
import '../widgets/quick_action_tile.dart';
import '../widgets/recent_chats_widget.dart';
import 'explore_screen.dart';
import 'mcq_screen.dart';
import 'resume_builder_screen.dart';
import 'settings_screen.dart';

class HomeScreen extends StatefulWidget {
  final ValueChanged<int> onNavigate;
  const HomeScreen({super.key, required this.onNavigate});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  String _name = 'Student';

  @override
  void initState() {
    super.initState();
    _loadName();
  }

  Future<void> _loadName() async {
    final name = await PrefsService.instance.getName();
    if (!mounted) return;
    setState(() => _name = name);
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    final crossAxisCount = width >= 900 ? 3 : (width >= 600 ? 3 : 2);

    return LayoutBuilder(
      builder: (context, constraints) {
        return SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(0, 0, 0, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClipRRect(
                borderRadius: const BorderRadius.only(
                  bottomLeft: Radius.circular(28),
                  bottomRight: Radius.circular(28),
                ),
                child: SizedBox(
                  height: 300,
                  child: HeroBackground(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const BrandMark(size: 44),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.start,
                                  children: [
                                    const Text(
                                      'Assalam-o-Alaikum 👋',
                                      style: TextStyle(
                                        color: AppColors.textMuted,
                                        fontSize: 13,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      _name,
                                      style: const TextStyle(
                                        color: AppColors.textPrimary,
                                        fontSize: 20,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              IconButton(
                                tooltip: 'Explore prompts',
                                icon: const Icon(Icons.explore_rounded,
                                    color: AppColors.textMuted),
                                onPressed: () {
                                  Navigator.of(context).push(
                                    MaterialPageRoute(
                                        builder: (_) => ExploreScreen(
                                            onNavigate: widget.onNavigate)),
                                  );
                                },
                              ),
                              IconButton(
                                tooltip: 'Settings',
                                icon: const Icon(Icons.settings_rounded,
                                    color: AppColors.textMuted),
                                onPressed: () async {
                                  await Navigator.of(context).push(
                                    MaterialPageRoute(
                                        builder: (_) =>
                                            const SettingsScreen()),
                                  );
                                  _loadName();
                                },
                              ),
                            ],
                          ),
                          const SizedBox(height: 22),
                          const Text(
                            'How can I help you today?',
                            style: TextStyle(
                              color: AppColors.textPrimary,
                              fontSize: 24,
                              fontWeight: FontWeight.w800,
                              height: 1.2,
                            ),
                          ),
                          const SizedBox(height: 16),
                          ComposeBar(
                            hint: 'Ask me anything…',
                            onSubmit: (text, _, {imageBytes, imageMimeType}) {
                              context
                                  .read<ChatProvider>()
                                  .seedPrompt(ChatModule.general, text);
                              widget.onNavigate(1);
                            },
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 18, 0, 0),
                child: SizedBox(
                  height: 84,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.only(right: 20),
                    children: [
                      _PopularTool(
                        icon: Icons.lightbulb_rounded,
                        label: 'Explain',
                        tint: const Color(0xFFFFB067),
                        onTap: () => widget.onNavigate(2),
                      ),
                      _PopularTool(
                        icon: Icons.quiz_rounded,
                        label: 'MCQs',
                        tint: const Color(0xFF6EC6FF),
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute(builder: (_) => const MCQScreen()),
                        ),
                      ),
                      _PopularTool(
                        icon: Icons.description_rounded,
                        label: 'Resume',
                        tint: const Color(0xFFB39DFF),
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute(
                              builder: (_) => const ResumeBuilderScreen()),
                        ),
                      ),
                      _PopularTool(
                        icon: Icons.record_voice_over_rounded,
                        label: 'Interview',
                        tint: const Color(0xFFFF9AA2),
                        onTap: () {
                          context.read<ChatProvider>().seedPrompt(
                                ChatModule.career,
                                "Let's start a mock interview. Ask me the first question for a fresh graduate applying for a software engineering internship in Pakistan.",
                              );
                          widget.onNavigate(1);
                        },
                      ),
                      _PopularTool(
                        icon: Icons.today_rounded,
                        label: 'Planner',
                        tint: const Color(0xFF7BE0AD),
                        onTap: () => widget.onNavigate(4),
                      ),
                      _PopularTool(
                        icon: Icons.code_rounded,
                        label: 'Coding',
                        tint: const Color(0xFFFFC978),
                        onTap: () {
                          context
                              .read<ChatProvider>()
                              .setModule(ChatModule.coding);
                          widget.onNavigate(1);
                        },
                      ),
                    ],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 6, 20, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Quick actions',
                      style: TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 12),
                    GridView.count(
                      crossAxisCount: crossAxisCount,
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      mainAxisSpacing: 12,
                      crossAxisSpacing: 12,
                      childAspectRatio: 1.05,
                      children: [
                        QuickActionTile(
                          icon: Icons.lightbulb_rounded,
                          title: 'Explain Concepts',
                          subtitle: 'Break down any topic step-by-step',
                          tint: const Color(0xFFFFB067),
                          onTap: () => widget.onNavigate(2),
                        ),
                        QuickActionTile(
                          icon: Icons.quiz_rounded,
                          title: 'Generate MCQs',
                          subtitle:
                              'Practice questions with instant feedback',
                          tint: const Color(0xFF6EC6FF),
                          onTap: () {
                            Navigator.of(context).push(
                              MaterialPageRoute(
                                  builder: (_) => const MCQScreen()),
                            );
                          },
                        ),
                        QuickActionTile(
                          icon: Icons.description_rounded,
                          title: 'Resume Builder',
                          subtitle: 'ATS-ready bullet points in seconds',
                          tint: const Color(0xFFB39DFF),
                          onTap: () {
                            Navigator.of(context).push(
                              MaterialPageRoute(
                                  builder: (_) =>
                                      const ResumeBuilderScreen()),
                            );
                          },
                        ),
                        QuickActionTile(
                          icon: Icons.record_voice_over_rounded,
                          title: 'Mock Interview',
                          subtitle: 'Practice with an AI interviewer',
                          tint: const Color(0xFFFF9AA2),
                          onTap: () {
                            context.read<ChatProvider>().seedPrompt(
                                  ChatModule.career,
                                  "Let's start a mock interview. Ask me the first question for a fresh graduate applying for a software engineering internship in Pakistan.",
                                );
                            widget.onNavigate(1);
                          },
                        ),
                        QuickActionTile(
                          icon: Icons.today_rounded,
                          title: 'Daily Planner',
                          subtitle: 'AI-built study schedules',
                          tint: const Color(0xFF7BE0AD),
                          onTap: () => widget.onNavigate(4),
                        ),
                        QuickActionTile(
                          icon: Icons.code_rounded,
                          title: 'Coding Help',
                          subtitle: 'Debug, learn, build faster',
                          tint: const Color(0xFFFFC978),
                          onTap: () {
                            context
                                .read<ChatProvider>()
                                .setModule(ChatModule.coding);
                            widget.onNavigate(1);
                          },
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    Material(
                      color: Colors.transparent,
                      child: InkWell(
                        borderRadius: BorderRadius.circular(18),
                        onTap: () {
                          Navigator.of(context).push(
                            MaterialPageRoute(
                                builder: (_) =>
                                    ExploreScreen(onNavigate: widget.onNavigate)),
                          );
                        },
                        child: Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            gradient: AppColors.accentGradient,
                            borderRadius: BorderRadius.circular(18),
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 44,
                                height: 44,
                                decoration: BoxDecoration(
                                  color: Colors.white.withOpacity(0.2),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: const Icon(Icons.explore_rounded,
                                    color: Colors.white, size: 22),
                              ),
                              const SizedBox(width: 14),
                              const Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Explore predefined prompts',
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontWeight: FontWeight.w700,
                                        fontSize: 14.5,
                                      ),
                                    ),
                                    SizedBox(height: 2),
                                    Text(
                                      'Study, career, coding & planning ideas ready to use',
                                      style: TextStyle(
                                        color: Colors.white70,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const Icon(Icons.arrow_forward_ios_rounded,
                                  color: Colors.white, size: 14),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),
                    RecentChatsWidget(onNavigate: widget.onNavigate),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// Compact icon + label used in the horizontal "Popular tools" row —
/// a quick-glance shortcut row sitting above the full quick-action grid,
/// the same pattern used by the reference apps' home screens.
class _PopularTool extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color tint;
  final VoidCallback onTap;
  const _PopularTool({
    required this.icon,
    required this.label,
    required this.tint,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 14),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: SizedBox(
            width: 64,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [tint, tint.withOpacity(0.65)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: tint.withOpacity(0.35),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Icon(icon, color: Colors.white, size: 24),
                ),
                const SizedBox(height: 6),
                Text(
                  label,
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
