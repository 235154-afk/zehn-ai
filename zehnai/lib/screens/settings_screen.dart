import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../providers/chat_provider.dart';
import '../services/gemini_service.dart';
import '../services/prefs_service.dart';
import '../services/search_service.dart';
import '../theme/app_theme.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 4,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Settings'),
          bottom: const TabBar(
            isScrollable: true,
            labelColor: AppColors.accentStart,
            unselectedLabelColor: AppColors.textMuted,
            indicatorColor: AppColors.accentStart,
            tabs: [
              Tab(text: 'Profile'),
              Tab(text: 'Notifications'),
              Tab(text: 'Modules'),
              Tab(text: 'Data & account'),
            ],
          ),
        ),
        body: const TabBarView(
          children: [
            _ProfileTab(),
            _NotificationsTab(),
            _ModulesTab(),
            _DataAccountTab(),
          ],
        ),
      ),
    );
  }
}

// ------------------------------------------------------------
//  PROFILE TAB
// ------------------------------------------------------------
class _ProfileTab extends StatefulWidget {
  const _ProfileTab();

  @override
  State<_ProfileTab> createState() => _ProfileTabState();
}

class _ProfileTabState extends State<_ProfileTab> {
  final _controller = TextEditingController();
  bool _loading = true;
  bool _saved = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final name = await PrefsService.instance.getName();
    if (!mounted) return;
    setState(() {
      _controller.text = name == 'Student' ? '' : name;
      _loading = false;
    });
  }

  Future<void> _save() async {
    await PrefsService.instance.setName(_controller.text);
    if (!mounted) return;
    setState(() => _saved = true);
    Future.delayed(const Duration(seconds: 2), () {
      if (mounted) setState(() => _saved = false);
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Center(
        child: CircularProgressIndicator(color: AppColors.accentStart),
      );
    }
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Your name',
              style: TextStyle(color: AppColors.textMuted, fontSize: 12.5)),
          const SizedBox(height: 6),
          TextField(
            controller: _controller,
            style: const TextStyle(color: AppColors.textPrimary),
            decoration: const InputDecoration(hintText: 'e.g. Ayesha'),
          ),
          const SizedBox(height: 6),
          const Text(
            'Used for the greeting on your Home screen. Stored only on this device.',
            style: TextStyle(color: AppColors.textMuted, fontSize: 11.5),
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: _save,
              child: Text(_saved ? 'Saved' : 'Save name'),
            ),
          ),
        ],
      ),
    );
  }
}

// ------------------------------------------------------------
//  NOTIFICATIONS TAB
// ------------------------------------------------------------
class _NotificationsTab extends StatefulWidget {
  const _NotificationsTab();

  @override
  State<_NotificationsTab> createState() => _NotificationsTabState();
}

class _NotificationsTabState extends State<_NotificationsTab> {
  bool _loading = true;
  bool _study = true;
  bool _planner = true;
  bool _updates = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final s = await PrefsService.instance.getStudyReminders();
    final p = await PrefsService.instance.getPlannerReminders();
    final u = await PrefsService.instance.getProductUpdates();
    if (!mounted) return;
    setState(() {
      _study = s;
      _planner = p;
      _updates = u;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Center(
        child: CircularProgressIndicator(color: AppColors.accentStart),
      );
    }
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        const Text(
          'These are local preference toggles. ZehnAI does not currently send '
          'push notifications — enabling these just controls what future '
          'reminders would include once notifications are wired up.',
          style: TextStyle(color: AppColors.textMuted, fontSize: 12, height: 1.4),
        ),
        const SizedBox(height: 16),
        _SwitchTile(
          title: 'Study reminders',
          subtitle: 'Nudges to keep up with concept practice',
          value: _study,
          onChanged: (v) {
            setState(() => _study = v);
            PrefsService.instance.setStudyReminders(v);
          },
        ),
        _SwitchTile(
          title: 'Planner reminders',
          subtitle: 'Reminders based on your daily plan',
          value: _planner,
          onChanged: (v) {
            setState(() => _planner = v);
            PrefsService.instance.setPlannerReminders(v);
          },
        ),
        _SwitchTile(
          title: 'Product updates',
          subtitle: 'Occasional news about new ZehnAI features',
          value: _updates,
          onChanged: (v) {
            setState(() => _updates = v);
            PrefsService.instance.setProductUpdates(v);
          },
        ),
      ],
    );
  }
}

class _SwitchTile extends StatelessWidget {
  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;
  const _SwitchTile({
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: SwitchListTile(
        activeColor: AppColors.accentStart,
        title: Text(title,
            style: const TextStyle(
                color: AppColors.textPrimary, fontWeight: FontWeight.w600)),
        subtitle: Text(subtitle,
            style: const TextStyle(color: AppColors.textMuted, fontSize: 12)),
        value: value,
        onChanged: onChanged,
      ),
    );
  }
}

// ------------------------------------------------------------
//  MODULES TAB
// ------------------------------------------------------------
class _ModulesTab extends StatefulWidget {
  const _ModulesTab();

  @override
  State<_ModulesTab> createState() => _ModulesTabState();
}

class _ModulesTabState extends State<_ModulesTab> {
  static const _modules = ['general', 'study', 'career', 'coding', 'planner'];
  static const _labels = {
    'general': 'General',
    'study': 'Study',
    'career': 'Career',
    'coding': 'Coding',
    'planner': 'Planner',
  };

  bool _loading = true;
  final Map<String, bool> _enabled = {};

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    for (final m in _modules) {
      _enabled[m] = await PrefsService.instance.isModuleEnabled(m);
    }
    if (!mounted) return;
    setState(() => _loading = false);
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Center(
        child: CircularProgressIndicator(color: AppColors.accentStart),
      );
    }
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        const Text(
          'Turn off modules you don\'t use. This only affects which quick '
          'actions are highlighted on Home — General chat always stays available.',
          style: TextStyle(color: AppColors.textMuted, fontSize: 12, height: 1.4),
        ),
        const SizedBox(height: 16),
        for (final m in _modules)
          Card(
            margin: const EdgeInsets.only(bottom: 10),
            child: SwitchListTile(
              activeColor: AppColors.accentStart,
              title: Text(_labels[m]!,
                  style: const TextStyle(
                      color: AppColors.textPrimary,
                      fontWeight: FontWeight.w600)),
              value: _enabled[m] ?? true,
              onChanged: m == 'general'
                  ? null
                  : (v) {
                      setState(() => _enabled[m] = v);
                      PrefsService.instance.setModuleEnabled(m, v);
                    },
            ),
          ),
      ],
    );
  }
}

// ------------------------------------------------------------
//  DATA & ACCOUNT TAB
// ------------------------------------------------------------
class _DataAccountTab extends StatelessWidget {
  const _DataAccountTab();

  Future<void> _exportData(BuildContext context) async {
    final sessions = context.read<ChatProvider>().recentSessions;
    final export = {
      'exportedAt': DateTime.now().toIso8601String(),
      'sessions': sessions.map((s) => s.toJson()).toList(),
    };
    final jsonStr = const JsonEncoder.withIndent('  ').convert(export);

    await Clipboard.setData(ClipboardData(text: jsonStr));
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(sessions.isEmpty
              ? 'No saved chats yet — nothing to export'
              : 'Copied ${sessions.length} session(s) as JSON to clipboard'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final configured = GeminiService.instance.isConfigured;
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Account',
                    style: TextStyle(
                        color: AppColors.textPrimary,
                        fontWeight: FontWeight.w700)),
                const SizedBox(height: 10),
                _InfoRow(label: 'App version', value: '1.0.0'),
                _InfoRow(
                  label: 'Groq API',
                  value: configured ? 'Connected' : 'Not configured',
                  valueColor: configured
                      ? AppColors.successStrong
                      : AppColors.errorStrong,
                ),
                _InfoRow(
                  label: 'Web Search',
                  value: SearchService.instance.isConfigured
                      ? 'Connected'
                      : 'Not configured',
                  valueColor: SearchService.instance.isConfigured
                      ? AppColors.successStrong
                      : AppColors.errorStrong,
                ),
                const _InfoRow(label: 'Plan', value: 'Free — no ads, no paywalls'),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Export your data',
                    style: TextStyle(
                        color: AppColors.textPrimary,
                        fontWeight: FontWeight.w700)),
                const SizedBox(height: 6),
                const Text(
                  'Copies your recent chat sessions as JSON to your clipboard, '
                  'so you can paste it into a file or another app.',
                  style: TextStyle(color: AppColors.textMuted, fontSize: 12, height: 1.4),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: () => _exportData(context),
                    icon: const Icon(Icons.download_rounded, size: 18),
                    label: const Text('Export chat history'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _InfoRow extends StatelessWidget {
  final String label;
  final String value;
  final Color? valueColor;
  const _InfoRow({required this.label, required this.value, this.valueColor});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(color: AppColors.textMuted)),
          Text(value,
              style: TextStyle(
                  color: valueColor ?? AppColors.textPrimary,
                  fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }
}
