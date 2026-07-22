import 'dart:convert';

import 'package:flutter/material.dart';

import '../services/gemini_service.dart';
import '../theme/app_theme.dart';

class MCQ {
  final String question;
  final List<String> options;
  final int correctIndex;
  final String? explanation;
  MCQ({
    required this.question,
    required this.options,
    required this.correctIndex,
    this.explanation,
  });
}

class MCQScreen extends StatefulWidget {
  const MCQScreen({super.key});

  @override
  State<MCQScreen> createState() => _MCQScreenState();
}

class _MCQScreenState extends State<MCQScreen> {
  final _subjectController = TextEditingController(text: 'FSc Physics');
  int _count = 5;
  static const _countOptions = [5, 10, 15];
  bool _loading = false;
  String? _error;
  List<MCQ> _questions = [];
  final Map<int, int> _selected = {};

  Future<void> _generate() async {
    final subject = _subjectController.text.trim();
    if (subject.isEmpty || _loading) return;
    setState(() {
      _loading = true;
      _error = null;
      _questions = [];
      _selected.clear();
    });

    final raw = await GeminiService.instance.generate(
      systemPrompt:
          "You generate multiple choice practice questions for Pakistani students. "
          "Reply ONLY with a valid JSON array. No markdown fences, no prose. "
          "Each element must have keys: question (string), options (array of exactly 4 strings), "
          "correctIndex (integer 0-3), explanation (short string).",
      userPrompt:
          "Generate $_count multiple choice questions about: $subject. "
          "Keep questions clear and exam-ready.",
    );

    try {
      final jsonStr = _extractJson(raw);
      final data = jsonDecode(jsonStr) as List;
      final parsed = data
          .map((e) => MCQ(
                question: (e['question'] ?? '').toString(),
                options: List<String>.from(
                    (e['options'] as List).map((x) => x.toString())),
                correctIndex: (e['correctIndex'] as num).toInt(),
                explanation: e['explanation']?.toString(),
              ))
          .where((m) => m.options.length == 4)
          .toList();
      if (parsed.isEmpty) throw Exception('No questions returned');
      setState(() {
        _loading = false;
        _questions = parsed;
      });
    } catch (e) {
      setState(() {
        _loading = false;
        _error =
            'Could not parse questions. Please try again.\n\nRaw response:\n$raw';
      });
    }
  }

  String _extractJson(String s) {
    final start = s.indexOf('[');
    final end = s.lastIndexOf(']');
    if (start == -1 || end == -1 || end <= start) return s;
    return s.substring(start, end + 1);
  }

  @override
  void dispose() {
    _subjectController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('MCQ Generator')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Subject / topic',
                        style: TextStyle(
                            color: AppColors.textMuted, fontSize: 12)),
                    const SizedBox(height: 6),
                    TextField(
                      controller: _subjectController,
                      style: const TextStyle(color: AppColors.textPrimary),
                      decoration: const InputDecoration(
                          hintText: 'e.g. Matric Chemistry — Acids & Bases'),
                    ),
                    const SizedBox(height: 12),
                    const Text('Number of questions',
                        style: TextStyle(color: AppColors.textMuted, fontSize: 12)),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        for (final n in _countOptions) ...[
                          ChoiceChip(
                            label: Text('$n'),
                            selected: _count == n,
                            selectedColor:
                                AppColors.accentStart.withOpacity(0.2),
                            labelStyle: TextStyle(
                              color: _count == n
                                  ? AppColors.accentStart
                                  : AppColors.textMuted,
                              fontWeight: FontWeight.w700,
                            ),
                            side: BorderSide(
                              color: _count == n
                                  ? AppColors.accentStart
                                  : AppColors.border,
                            ),
                            onSelected: (_) => setState(() => _count = n),
                          ),
                          const SizedBox(width: 8),
                        ],
                      ],
                    ),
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
                        label: Text(_loading ? 'Generating…' : 'Generate MCQs'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            if (_error != null) ...[
              const SizedBox(height: 16),
              Text(_error!, style: const TextStyle(color: Colors.redAccent)),
            ],
            if (_questions.isNotEmpty) ...[
              const SizedBox(height: 16),
              _ScoreBanner(
                answered: _selected.length,
                total: _questions.length,
                correct: _selected.entries
                    .where((e) => e.value == _questions[e.key].correctIndex)
                    .length,
              ),
            ],
            const SizedBox(height: 16),
            for (int i = 0; i < _questions.length; i++)
              _MCQCard(
                index: i,
                mcq: _questions[i],
                selected: _selected[i],
                onSelect: (opt) => setState(() => _selected[i] = opt),
              ),
            if (_questions.isNotEmpty && _selected.length == _questions.length)
              _ResultsCard(
                correct: _selected.entries
                    .where((e) => e.value == _questions[e.key].correctIndex)
                    .length,
                total: _questions.length,
                onRetry: _generate,
              ),
          ],
        ),
      ),
    );
  }
}

class _MCQCard extends StatelessWidget {
  final int index;
  final MCQ mcq;
  final int? selected;
  final ValueChanged<int> onSelect;

  const _MCQCard({
    required this.index,
    required this.mcq,
    required this.selected,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Question ${index + 1}',
                  style: const TextStyle(
                      color: AppColors.accentStart,
                      fontWeight: FontWeight.w700,
                      fontSize: 12)),
              const SizedBox(height: 6),
              Text(mcq.question,
                  style: const TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      height: 1.4)),
              const SizedBox(height: 12),
              for (int i = 0; i < mcq.options.length; i++)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: _OptionTile(
                    label: mcq.options[i],
                    letter: String.fromCharCode(65 + i),
                    state: _stateFor(i),
                    onTap: selected == null ? () => onSelect(i) : null,
                  ),
                ),
              if (selected != null && mcq.explanation != null) ...[
                const SizedBox(height: 6),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceAlt,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(mcq.explanation!,
                      style: const TextStyle(
                          color: AppColors.textMuted,
                          fontSize: 13,
                          height: 1.4)),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  _OptionState _stateFor(int i) {
    if (selected == null) return _OptionState.idle;
    if (i == mcq.correctIndex) return _OptionState.correct;
    if (i == selected) return _OptionState.wrong;
    return _OptionState.dim;
  }
}

enum _OptionState { idle, correct, wrong, dim }

class _OptionTile extends StatelessWidget {
  final String label;
  final String letter;
  final _OptionState state;
  final VoidCallback? onTap;
  const _OptionTile({
    required this.label,
    required this.letter,
    required this.state,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    Color border = AppColors.border;
    Color bg = AppColors.surfaceAlt;
    Color textColor = AppColors.textPrimary;
    IconData? trailing;
    Color trailingColor = AppColors.textMuted;

    switch (state) {
      case _OptionState.correct:
        border = AppColors.successBorder;
        bg = AppColors.successBg;
        trailing = Icons.check_circle_rounded;
        trailingColor = AppColors.successStrong;
        break;
      case _OptionState.wrong:
        border = AppColors.errorBorder;
        bg = AppColors.errorBg;
        trailing = Icons.cancel_rounded;
        trailingColor = AppColors.errorStrong;
        break;
      case _OptionState.dim:
        textColor = AppColors.textMuted;
        break;
      case _OptionState.idle:
        break;
    }

    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          decoration: BoxDecoration(
            color: bg,
            border: Border.all(color: border),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            children: [
              Container(
                width: 28,
                height: 28,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: AppColors.background,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: AppColors.border),
                ),
                child: Text(letter,
                    style: const TextStyle(
                        color: AppColors.textPrimary,
                        fontWeight: FontWeight.w700,
                        fontSize: 13)),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(label,
                    style: TextStyle(color: textColor, fontSize: 14)),
              ),
              if (trailing != null)
                Icon(trailing, color: trailingColor, size: 20),
            ],
          ),
        ),
      ),
    );
  }
}

class _ScoreBanner extends StatelessWidget {
  final int answered;
  final int total;
  final int correct;
  const _ScoreBanner({
    required this.answered,
    required this.total,
    required this.correct,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.surfaceAlt,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text('$answered / $total answered',
              style: const TextStyle(color: AppColors.textMuted, fontSize: 13)),
          Text('Score: $correct / $answered',
              style: const TextStyle(
                  color: AppColors.accentStart,
                  fontWeight: FontWeight.w700,
                  fontSize: 13)),
        ],
      ),
    );
  }
}

class _ResultsCard extends StatelessWidget {
  final int correct;
  final int total;
  final VoidCallback onRetry;
  const _ResultsCard({
    required this.correct,
    required this.total,
    required this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    final pct = total == 0 ? 0 : ((correct / total) * 100).round();
    final good = pct >= 70;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            Icon(
              good ? Icons.emoji_events_rounded : Icons.replay_rounded,
              color: good ? const Color(0xFFFFD166) : AppColors.accentStart,
              size: 40,
            ),
            const SizedBox(height: 10),
            Text('Quiz complete!',
                style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 17,
                    fontWeight: FontWeight.w800)),
            const SizedBox(height: 6),
            Text('You scored $correct out of $total ($pct%)',
                style: const TextStyle(color: AppColors.textMuted)),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: onRetry,
                icon: const Icon(Icons.refresh_rounded, size: 18),
                label: const Text('Generate new questions'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
