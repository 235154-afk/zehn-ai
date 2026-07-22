import 'package:flutter/foundation.dart';

import '../models/chat_message.dart';
import '../models/chat_session.dart';
import '../models/search_result.dart';
import '../services/chat_history_service.dart';
import '../services/gemini_service.dart';
import '../services/search_service.dart';
import '../utils/token_utils.dart';

/// Keeps per-module chat history alive across tab switches, and persists
/// completed conversations locally so they can be resumed from Home.
class ChatProvider extends ChangeNotifier {
  final Map<ChatModule, List<ChatMessage>> _histories = {
    for (final m in ChatModule.values) m: <ChatMessage>[],
  };

  // Tracks which saved session (if any) the active conversation in each
  // module belongs to, so continuing a resumed chat updates the same entry
  // instead of creating a duplicate.
  final Map<ChatModule, String> _sessionIds = {};

  ChatModule _activeModule = ChatModule.general;
  bool _isSending = false;
  String? _pendingSeedPrompt;
  List<ChatSession> _recentSessions = [];

  ChatProvider() {
    _loadRecentSessions();
  }

  ChatModule get activeModule => _activeModule;
  bool get isSending => _isSending;
  List<ChatMessage> get messages => _histories[_activeModule]!;
  List<ChatSession> get recentSessions => _recentSessions;

  Future<void> _loadRecentSessions() async {
    final sessions = await ChatHistoryService.instance.loadSessions();
    _recentSessions = sessions;
    notifyListeners();
  }

  void setModule(ChatModule module) {
    if (_activeModule == module) return;
    _activeModule = module;
    notifyListeners();
  }

  /// Queue a prompt to be sent as soon as the chat screen opens.
  void seedPrompt(ChatModule module, String prompt) {
    _activeModule = module;
    _pendingSeedPrompt = prompt;
    notifyListeners();
  }

  String? consumeSeedPrompt() {
    final p = _pendingSeedPrompt;
    _pendingSeedPrompt = null;
    return p;
  }

  /// Loads a previously saved session back into its module's active
  /// conversation, so the user can continue exactly where they left off.
  void resumeSession(ChatSession session) {
    _histories[session.module] = List.from(session.messages);
    _sessionIds[session.module] = session.id;
    _activeModule = session.module;
    notifyListeners();
  }

  void clearActive() {
    _histories[_activeModule] = [];
    _sessionIds.remove(_activeModule);
    notifyListeners();
  }

  bool get webSearchAvailable => SearchService.instance.isConfigured;

  /// Detects questions about who built/owns ZehnAI — e.g. "who is the
  /// founder of this app", "who coded you", "who is your developer".
  /// The LLM has no reliable knowledge of this, and a live web search for
  /// "ZehnAI" pulls back unrelated people/projects with similar names —
  /// so this is answered directly instead of trusting either of those.
  bool _isIdentityQuestion(String text) {
    final t = text.toLowerCase();
    final role = RegExp(
            r'\b(founder|developer|coder|creator|author|programmer|owner)\b')
        .hasMatch(t);
    final whoMade = RegExp(
            r'\bwho\s+(is|are|made|built|created|developed|coded|owns|designed)\b')
        .hasMatch(t);
    final aboutSelf = t.contains('zehnai') ||
        t.contains('this app') ||
        t.contains('this chat') ||
        RegExp(r'\byour\b').hasMatch(t) ||
        RegExp(r'\byou\b').hasMatch(t);
    return (role || whoMade) && aboutSelf;
  }

  static const _identityAnswer =
      "ZehnAI was built by **Muhammad Talal Tariq (MTT)** — a Computer "
      "Science student and the founder of **MTT Digital Studio**, a "
      "freelance creative-tech brand doing full-stack development, "
      "branding, and design work.\n\n"
      "You can find him here:\n"
      "- LinkedIn: [muhammad-talal-tariq-02a629378](https://www.linkedin.com/in/muhammad-talal-tariq-02a629378/)\n"
      "- GitHub: [235154-afk](https://github.com/235154-afk)\n"
      "- Netlify: [talaltariq15437](https://app.netlify.com/teams/talaltariq15437/projects)";

  static final _identitySources = [
    const SearchResult(
      title: 'Muhammad Talal Tariq — LinkedIn',
      url: 'https://www.linkedin.com/in/muhammad-talal-tariq-02a629378/',
      snippet: 'Founder of MTT Digital Studio; builder of ZehnAI.',
    ),
    const SearchResult(
      title: '235154-afk — GitHub',
      url: 'https://github.com/235154-afk',
      snippet: 'GitHub profile of ZehnAI\'s developer, Muhammad Talal Tariq.',
    ),
    const SearchResult(
      title: 'talaltariq15437 — Netlify',
      url: 'https://app.netlify.com/teams/talaltariq15437/projects',
      snippet: 'Netlify projects team for MTT Digital Studio.',
    ),
  ];

  Future<void> send(
    String userText, {
    bool useWebSearch = false,
    List<int>? imageBytes,
    String? imageMimeType,
  }) async {
    final trimmed = userText.trim();
    if (trimmed.isEmpty || _isSending) return;

    final list = _histories[_activeModule]!;
    list.add(ChatMessage(role: MessageRole.user, text: trimmed));

    if (_isIdentityQuestion(trimmed)) {
      list.add(ChatMessage(
        role: MessageRole.ai,
        text: _identityAnswer,
        sources: useWebSearch ? _identitySources : null,
      ));
      notifyListeners();
      await _persistActiveSession();
      return;
    }

    _isSending = true;
    notifyListeners();

    List<SearchResult> sources = [];
    if (useWebSearch && SearchService.instance.isConfigured) {
      sources = await SearchService.instance.search(trimmed);
    }

    final history = list
        .map((m) => (
              role: m.role == MessageRole.user ? 'user' : 'model',
              text: m.text,
            ))
        .toList();

    final systemPrompt = sources.isEmpty
        ? _activeModule.systemPrompt
        : '${_activeModule.systemPrompt}\n\n'
            'You have been given live web search results below to help answer '
            "the user's most recent message. Use them where relevant and cite "
            'them inline using [1], [2] etc. matching the numbers below. '
            "If the results don't actually help answer the question, ignore "
            'them and answer from your own knowledge instead — never fabricate '
            'a citation number that isn\'t in this list.\n\n'
            '${_formatSourcesForPrompt(sources)}';

    // Pre-send token budget check. This only trims the copy of history we
    // send to the API — the full conversation the user sees (`list`) is
    // never touched. Groq's free/on-demand tier caps at 8000 tokens per
    // minute; we leave headroom under that so a normal reply doesn't push
    // the *total* (prompt + reply) over the limit.
    final apiHistory = _fitToTokenBudget(systemPrompt, history);

    final reply = await GeminiService.instance.chat(
      systemPrompt: systemPrompt,
      history: apiHistory,
      imageBytes: imageBytes,
      imageMimeType: imageMimeType,
    );

    list.add(ChatMessage(
      role: MessageRole.ai,
      text: reply,
      sources: sources.isEmpty ? null : sources,
    ));
    _isSending = false;
    notifyListeners();

    await _persistActiveSession();
  }

  /// Target ceiling for a single request, leaving headroom under Groq's
  /// 8000 TPM limit for the model's own reply.
  static const int _tokenBudget = 7000;

  /// Trims [history] to fit under [_tokenBudget] tokens (system prompt +
  /// history combined) WITHOUT mutating the caller's list. Strategy:
  /// 1. Drop oldest messages first (always keeping the newest one, which
  ///    usually carries the attachment/question that matters most).
  /// 2. If the newest message alone is still over budget, truncate its
  ///    text further.
  List<({String role, String text})> _fitToTokenBudget(
    String systemPrompt,
    List<({String role, String text})> history,
  ) {
    if (history.isEmpty) return history;

    final systemTokens = estimateTokens(systemPrompt);
    var trimmed = List<({String role, String text})>.from(history);

    int totalTokens() =>
        systemTokens + trimmed.fold(0, (sum, m) => sum + estimateTokens(m.text));

    // Drop oldest turns (but always keep at least the last message) until
    // we're under budget.
    while (totalTokens() > _tokenBudget && trimmed.length > 1) {
      trimmed.removeAt(0);
    }

    // If even the single remaining (newest) message blows the budget on
    // its own — e.g. a huge attachment — truncate its text directly.
    if (totalTokens() > _tokenBudget && trimmed.isNotEmpty) {
      final last = trimmed.last;
      final allowedTokens = (_tokenBudget - systemTokens).clamp(200, 1 << 30);
      final allowedChars = allowedTokens * 4;
      if (last.text.length > allowedChars) {
        trimmed[trimmed.length - 1] = (
          role: last.role,
          text: '${last.text.substring(0, allowedChars)}\n\n…(trimmed to fit)',
        );
      }
    }

    return trimmed;
  }

  String _formatSourcesForPrompt(List<SearchResult> sources) {
    final buffer = StringBuffer('Web search results:\n');
    for (var i = 0; i < sources.length; i++) {
      final s = sources[i];
      buffer.writeln('[${i + 1}] ${s.title} (${s.domain})');
      buffer.writeln(s.snippet);
      buffer.writeln();
    }
    return buffer.toString();
  }

  Future<void> _persistActiveSession() async {
    final list = _histories[_activeModule]!;
    if (list.isEmpty) return;

    final id = _sessionIds[_activeModule] ??
        '${_activeModule.name}_${DateTime.now().millisecondsSinceEpoch}';
    _sessionIds[_activeModule] = id;

    final session = ChatSession(
      id: id,
      module: _activeModule,
      messages: List.from(list),
      lastUpdated: DateTime.now(),
    );

    await ChatHistoryService.instance.upsertSession(session);
    await _loadRecentSessions();
  }
}
