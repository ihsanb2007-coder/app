import 'package:material_ui/material_ui.dart';

import '../../core/state/app_state.dart';
import '../../core/theme/app_theme.dart';

class AiCoachScreen extends StatefulWidget {
  const AiCoachScreen({super.key, required this.state});

  final AppState state;

  @override
  State<AiCoachScreen> createState() => _AiCoachScreenState();
}

class _AiCoachScreenState extends State<AiCoachScreen> {
  final _promptController = TextEditingController();
  final List<_ChatMessage> _messages = [
    const _ChatMessage(
      isUser: false,
      text: 'Hi! I am your FOCUS HQ Coach. All insights are grounded strictly in your recorded focus sessions, usage summaries, and mood check-ins.',
    ),
  ];

  @override
  void dispose() {
    _promptController.dispose();
    super.dispose();
  }

  void _sendPrompt() {
    final text = _promptController.text.trim();
    if (text.isEmpty) return;

    if (!widget.state.consents.aiCoachingEnabled) {
      setState(() {
        _messages.add(_ChatMessage(isUser: true, text: text));
        _messages.add(
          const _ChatMessage(
            isUser: false,
            text: 'AI Coaching is currently disabled in Privacy Centre. Enable it below to receive personalized analysis.',
          ),
        );
      });
      _promptController.clear();
      return;
    }

    final recs = widget.state.aiRecommendations;
    final reply = recs.isNotEmpty
        ? '${recs.first.title}: ${recs.first.summary} For "$text", start with a focused 25-minute block and mute non-urgent notifications.'
        : 'Start with a 25-minute Deep Work block and log how you feel afterward.';

    setState(() {
      _messages.add(_ChatMessage(isUser: true, text: text));
      _messages.add(_ChatMessage(isUser: false, text: reply));
    });
    _promptController.clear();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final recs = widget.state.aiRecommendations;

    return ListView(
      padding: const EdgeInsets.all(AppSpacing.md),
      children: [
        Card(
          child: SwitchListTile(
            title: const Text('AI Coaching Processing'),
            subtitle: const Text(
              'Opt-in analysis of your focus sessions & usage patterns',
            ),
            value: widget.state.consents.aiCoachingEnabled,
            onChanged: (v) => widget.state.updateConsents(
              widget.state.consents.copyWith(aiCoachingEnabled: v),
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Grounded Recommendations',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                ...recs.map(
                  (r) => ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(
                      Icons.insights_outlined,
                      color: AppColors.indigo,
                    ),
                    title: Text(
                      r.title,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    subtitle: Text(r.summary),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Ask AI Coach',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                ..._messages.map(
                  (m) => Align(
                    alignment: m.isUser
                        ? Alignment.centerRight
                        : Alignment.centerLeft,
                    child: Container(
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: m.isUser
                            ? theme.colorScheme.primary
                            : theme.colorScheme.surfaceContainerHighest,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        m.text,
                        style: TextStyle(color: m.isUser ? Colors.white : null),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _promptController,
                        decoration: const InputDecoration(
                          hintText: 'Ask how to improve your focus routine...',
                        ),
                        onSubmitted: (_) => _sendPrompt(),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    FilledButton(
                      onPressed: _sendPrompt,
                      child: const Text('Send'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _ChatMessage {
  const _ChatMessage({required this.isUser, required this.text});
  final bool isUser;
  final String text;
}
