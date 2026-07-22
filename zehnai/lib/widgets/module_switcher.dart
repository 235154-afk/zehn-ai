import 'package:flutter/material.dart';

import '../models/chat_message.dart';
import '../theme/app_theme.dart';

class ModuleSwitcher extends StatelessWidget {
  final ChatModule active;
  final ValueChanged<ChatModule> onChanged;

  const ModuleSwitcher({
    super.key,
    required this.active,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 40,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: ChatModule.values.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (context, i) {
          final m = ChatModule.values[i];
          final selected = m == active;
          return Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: () => onChanged(m),
              borderRadius: BorderRadius.circular(20),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                decoration: BoxDecoration(
                  gradient: selected ? AppColors.accentGradient : null,
                  color: selected ? null : AppColors.surface,
                  border: Border.all(
                    color: selected
                        ? Colors.transparent
                        : AppColors.border,
                  ),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  m.label,
                  style: TextStyle(
                    color: selected ? Colors.white : AppColors.textMuted,
                    fontWeight:
                        selected ? FontWeight.w700 : FontWeight.w500,
                    fontSize: 13.5,
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
