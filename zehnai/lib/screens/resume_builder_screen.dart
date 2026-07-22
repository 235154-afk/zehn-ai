import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_markdown/flutter_markdown.dart';

import '../services/gemini_service.dart';
import '../theme/app_theme.dart';

/// Standalone full-screen wrapper (kept for direct navigation from Home).
class ResumeBuilderScreen extends StatelessWidget {
  const ResumeBuilderScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Resume Builder')),
      body: const SingleChildScrollView(
        padding: EdgeInsets.all(20),
        child: ResumeBuilderBody(),
      ),
    );
  }
}

/// Reusable form + output — embedded directly inside the Career tab too.
class ResumeBuilderBody extends StatefulWidget {
  const ResumeBuilderBody({super.key});

  @override
  State<ResumeBuilderBody> createState() => _ResumeBuilderBodyState();
}

class _ResumeBuilderBodyState extends State<ResumeBuilderBody> {
  final _role = TextEditingController();
  final _task = TextEditingController();
  final _context = TextEditingController();
  bool _loading = false;
  String? _output;

  Future<void> _generate() async {
    if (_loading) return;
    if (_role.text.trim().isEmpty || _task.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Fill in role and task at minimum')),
      );
      return;
    }
    setState(() {
      _loading = true;
      _output = null;
    });
    final res = await GeminiService.instance.generate(
      systemPrompt:
          "You are an expert ATS-optimized resume writer. Produce 5 to 7 strong resume bullet points "
          "using the XYZ formula (Accomplished [X] as measured by [Y] by doing [Z]). "
          "Start each bullet with a strong past-tense action verb. Include realistic metrics where possible. "
          "Reply as a Markdown bulleted list only — no headings, no extra prose.",
      userPrompt:
          "Role: ${_role.text.trim()}\nTask/responsibility: ${_task.text.trim()}\n"
          "Extra context: ${_context.text.trim().isEmpty ? 'none' : _context.text.trim()}",
    );
    if (!mounted) return;
    setState(() {
      _loading = false;
      _output = res;
    });
  }

  @override
  void dispose() {
    _role.dispose();
    _task.dispose();
    _context.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _Field(
            label: 'Your role',
            hint: 'e.g. Marketing Intern, Frontend Developer',
            controller: _role),
        const SizedBox(height: 12),
        _Field(
            label: 'What did you do?',
            hint: 'e.g. Managed the Instagram content calendar',
            controller: _task,
            maxLines: 3),
        const SizedBox(height: 12),
        _Field(
            label: 'Extra context (optional)',
            hint: 'Tools, results, team size, timeframe…',
            controller: _context,
            maxLines: 3),
        const SizedBox(height: 16),
        SizedBox(
          width: double.infinity,
          child: ElevatedButton.icon(
            onPressed: _loading ? null : _generate,
            icon: _loading
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(
                        strokeWidth: 2, color: Colors.white))
                : const Icon(Icons.auto_awesome_rounded, size: 18),
            label: Text(_loading ? 'Writing bullets…' : 'Generate bullets'),
          ),
        ),
        if (_output != null) ...[
          const SizedBox(height: 20),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Text('Your resume bullets',
                          style: TextStyle(
                              color: AppColors.textPrimary,
                              fontWeight: FontWeight.w700)),
                      const Spacer(),
                      TextButton.icon(
                        onPressed: () {
                          Clipboard.setData(ClipboardData(text: _output!));
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Copied all bullets')),
                          );
                        },
                        icon: const Icon(Icons.copy_rounded,
                            size: 16, color: AppColors.accentStart),
                        label: const Text('Copy all',
                            style: TextStyle(color: AppColors.accentStart)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  MarkdownBody(
                    data: _output!,
                    selectable: true,
                    styleSheet: MarkdownStyleSheet.fromTheme(Theme.of(context))
                        .copyWith(
                      p: const TextStyle(
                          color: AppColors.textPrimary,
                          fontSize: 14.5,
                          height: 1.5),
                      listBullet: const TextStyle(
                          color: AppColors.textPrimary, fontSize: 14.5),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class _Field extends StatelessWidget {
  final String label;
  final String hint;
  final TextEditingController controller;
  final int maxLines;
  const _Field({
    required this.label,
    required this.hint,
    required this.controller,
    this.maxLines = 1,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label,
            style: const TextStyle(color: AppColors.textMuted, fontSize: 12.5)),
        const SizedBox(height: 6),
        TextField(
          controller: controller,
          minLines: 1,
          maxLines: maxLines,
          style: const TextStyle(color: AppColors.textPrimary),
          decoration: InputDecoration(hintText: hint),
        ),
      ],
    );
  }
}
