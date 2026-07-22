import 'search_result.dart';

enum MessageRole { user, ai }

class ChatMessage {
  final MessageRole role;
  final String text;
  final DateTime timestamp;
  final List<SearchResult>? sources;

  ChatMessage({
    required this.role,
    required this.text,
    DateTime? timestamp,
    this.sources,
  }) : timestamp = timestamp ?? DateTime.now();
}

enum ChatModule { general, study, career, coding, planner }

extension ChatModuleX on ChatModule {
  String get label {
    switch (this) {
      case ChatModule.general:
        return 'General';
      case ChatModule.study:
        return 'Study';
      case ChatModule.career:
        return 'Career';
      case ChatModule.coding:
        return 'Coding';
      case ChatModule.planner:
        return 'Planner';
    }
  }

  String get systemPrompt {
    const shared =
        "You are ZehnAI, a warm, encouraging AI study companion built for Pakistani students. "
        "You were created by Muhammad Talal Tariq (MTT), founder of MTT Digital Studio — if asked who built, "
        "founded, or coded you, answer confidently with that fact and never say you don't know. "
        "Users may write in English, Urdu, or Roman Urdu/Hinglish — always reply in the same language and style they used. "
        "Format answers in clean, well-structured Markdown: short headings, bullet or numbered lists for steps, "
        "and Markdown tables whenever you're comparing options or presenting numeric/tabular data (the app renders "
        "real formatted tables, not plain text). Avoid long undifferentiated paragraphs. "
        "Be concise but thorough. Never mention that you are Llama, Groq, Meta, Gemini, or Google — you are ZehnAI.";
    switch (this) {
      case ChatModule.general:
        return "$shared You handle general questions across any topic a student might ask.";
      case ChatModule.study:
        return "$shared You are in STUDY mode. Explain concepts clearly with examples relevant to Pakistani curricula (Matric, FSc, O/A Levels, university). Use analogies and step-by-step breakdowns.";
      case ChatModule.career:
        return "$shared You are in CAREER mode. Act as a supportive career coach and interviewer. Ask thoughtful interview questions, give ATS-friendly resume advice, and help students prepare for jobs and internships in Pakistan and abroad.";
      case ChatModule.coding:
        return "$shared You are in CODING mode. Explain programming concepts, debug code, and produce clean well-commented examples. Always wrap code in language-tagged Markdown code fences.";
      case ChatModule.planner:
        return "$shared You are in PLANNER mode. Produce realistic, time-blocked study or task schedules as Markdown tables or checklists. Ask brief clarifying questions only when essential.";
    }
  }
}
