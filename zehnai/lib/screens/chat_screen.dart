import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/chat_message.dart';
import '../providers/chat_provider.dart';
import '../theme/app_theme.dart';
import '../widgets/brand_mark.dart';
import '../widgets/compose_bar.dart';
import '../widgets/message_bubble.dart';
import '../widgets/module_switcher.dart';

class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final _scroll = ScrollController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _maybeSendSeed());
  }

  @override
  void didUpdateWidget(covariant ChatScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    WidgetsBinding.instance.addPostFrameCallback((_) => _maybeSendSeed());
  }

  void _maybeSendSeed() {
    final chat = context.read<ChatProvider>();
    final seed = chat.consumeSeedPrompt();
    if (seed != null && seed.isNotEmpty) {
      chat.send(seed).then((_) => _scrollToBottom());
    }
  }

  void _scrollToBottom() {
    Future.delayed(const Duration(milliseconds: 80), () {
      if (!_scroll.hasClients) return;
      _scroll.animateTo(
        _scroll.position.maxScrollExtent,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
      );
    });
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final chat = context.watch<ChatProvider>();
    final messages = chat.messages;

    WidgetsBinding.instance.addPostFrameCallback((_) => _scrollToBottom());

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 10, 20, 6),
          child: Row(
            children: [
              const BrandMark(size: 36),
              const SizedBox(width: 10),
              const Expanded(
                child: Text(
                  'ZehnAI Chat',
                  style: TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              IconButton(
                tooltip: 'Clear chat',
                icon: const Icon(Icons.delete_outline_rounded,
                    color: AppColors.textMuted),
                onPressed: messages.isEmpty
                    ? null
                    : () => context.read<ChatProvider>().clearActive(),
              ),
            ],
          ),
        ),
        ModuleSwitcher(
          active: chat.activeModule,
          onChanged: (m) => context.read<ChatProvider>().setModule(m),
        ),
        const SizedBox(height: 6),
        Expanded(
          child: messages.isEmpty
              ? _EmptyState(module: chat.activeModule)
              : ListView.builder(
                  controller: _scroll,
                  padding:
                      const EdgeInsets.fromLTRB(16, 8, 16, 8),
                  itemCount: messages.length + (chat.isSending ? 1 : 0),
                  itemBuilder: (context, i) {
                    if (i >= messages.length) {
                      return const _TypingIndicator();
                    }
                    return MessageBubble(message: messages[i]);
                  },
                ),
        ),
        Padding(
          padding: EdgeInsets.fromLTRB(
              16, 6, 16, MediaQuery.of(context).viewInsets.bottom + 12),
          child: ComposeBar(
            enabled: !chat.isSending,
            hint: chat.isSending ? 'ZehnAI is typing…' : 'Type your message…',
            showWebSearchToggle: chat.webSearchAvailable,
            onSubmit: (text, useWebSearch, {imageBytes, imageMimeType}) {
              context
                  .read<ChatProvider>()
                  .send(
                    text,
                    useWebSearch: useWebSearch,
                    imageBytes: imageBytes,
                    imageMimeType: imageMimeType,
                  )
                  .then((_) => _scrollToBottom());
            },
          ),
        ),
      ],
    );
  }
}

class _EmptyState extends StatelessWidget {
  final ChatModule module;
  const _EmptyState({required this.module});

  String get _hint {
    switch (module) {
      case ChatModule.general:
        return 'Ask anything — in English, Urdu, or Roman Urdu.';
      case ChatModule.study:
        return 'Try: "Explain photosynthesis for FSc Biology"';
      case ChatModule.career:
        return 'Try: "Give me 5 mock interview questions for a data analyst"';
      case ChatModule.coding:
        return 'Try: "Explain recursion with a Python example"';
      case ChatModule.planner:
        return 'Try: "Plan my week for FSc Physics + Chemistry"';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const BrandMark(size: 72),
            const SizedBox(height: 16),
            Text(
              '${module.label} mode',
              style: const TextStyle(
                color: AppColors.textPrimary,
                fontSize: 18,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              _hint,
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppColors.textMuted),
            ),
          ],
        ),
      ),
    );
  }
}

class _TypingIndicator extends StatefulWidget {
  const _TypingIndicator();

  @override
  State<_TypingIndicator> createState() => _TypingIndicatorState();
}

class _TypingIndicatorState extends State<_TypingIndicator>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 1000))
        ..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        children: [
          const BrandMark(size: 32, radiusFactor: 0.3),
          const SizedBox(width: 10),
          Container(
            padding:
                const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: AppColors.surface,
              border: Border.all(color: AppColors.border),
              borderRadius: BorderRadius.circular(16),
            ),
            child: AnimatedBuilder(
              animation: _c,
              builder: (context, _) {
                return Row(
                  mainAxisSize: MainAxisSize.min,
                  children: List.generate(3, (i) {
                    final t = ((_c.value + i * 0.15) % 1.0);
                    final opacity = 0.3 + (0.7 * (1 - (t - 0.5).abs() * 2)).clamp(0.0, 1.0);
                    return Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 3),
                      child: Opacity(
                        opacity: opacity,
                        child: Container(
                          width: 7,
                          height: 7,
                          decoration: const BoxDecoration(
                            color: AppColors.accentStart,
                            shape: BoxShape.circle,
                          ),
                        ),
                      ),
                    );
                  }),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
