import 'package:material_ui/material_ui.dart';

import '../../core/models/wellbeing_models.dart';
import '../../core/state/app_state.dart';
import '../../core/theme/app_theme.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key, required this.state, required this.onNavigate});

  final AppState state;
  final void Function(int index) onNavigate;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final goalProgress = (state.todayFocusedMinutes / state.dailyGoalMinutes)
        .clamp(0.0, 1.0);
    final blockedAppsCount = state.appRestrictions
        .where((a) => a.isBlocked)
        .length;
    final reelsProtectedCount = state.appRestrictions
        .where((a) => a.blockReelsShorts)
        .length;
    final recs = state.aiRecommendations;

    return ListView(
      padding: const EdgeInsets.all(AppSpacing.md),
      children: [
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Welcome back, ${state.displayName}',
                    style: theme.textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Level ${state.currentLevel} • ${state.totalXp} XP • ${state.currentStreak} day streak',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: AppColors.slate500,
                    ),
                  ),
                ],
              ),
            ),
            Chip(
              avatar: Icon(
                state.strictModeEnabled ? Icons.lock : Icons.shield_outlined,
                size: 16,
                color: state.strictModeEnabled
                    ? AppColors.rose
                    : AppColors.emerald,
              ),
              label: Text(state.activeMode.label),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),

        // Today's Focus & Goal Card
        Card(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      "Today's Focus Goal",
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      '${state.todayFocusedMinutes} / ${state.dailyGoalMinutes} min',
                      style: theme.textTheme.titleSmall?.copyWith(
                        color: theme.colorScheme.primary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.sm),
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: LinearProgressIndicator(
                    value: goalProgress,
                    minHeight: 10,
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.sm,
                  children: [
                    FilledButton.icon(
                      onPressed: () {
                        if (state.activeSession == null) {
                          state.startFocusSession(
                            timerType: FocusTimerType.pomodoro,
                            durationMinutes: 25,
                            strictMode: false,
                          );
                        }
                        onNavigate(1);
                      },
                      icon: const Icon(Icons.play_arrow_rounded),
                      label: Text(
                        state.activeSession == null
                            ? 'Start 25m Focus'
                            : 'View Active Session',
                      ),
                    ),
                    OutlinedButton.icon(
                      onPressed: () => onNavigate(2),
                      icon: const Icon(Icons.block_rounded),
                      label: const Text('Configure Blocker'),
                    ),
                    OutlinedButton.icon(
                      onPressed: () => onNavigate(5),
                      icon: const Icon(Icons.checklist_rounded),
                      label: const Text('Today\'s Tasks'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.md),

        // Quick Metrics Row
        Row(
          children: [
            Expanded(
              child: _MetricTile(
                title: 'Blocked Apps',
                value: '$blockedAppsCount',
                subtitle: '$reelsProtectedCount Reels/Shorts rules',
                icon: Icons.phonelink_lock_rounded,
                color: AppColors.indigo,
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: _MetricTile(
                title: 'Permission Health',
                value: '${state.permissionHealth.healthScore}%',
                subtitle: state.permissionHealth.platformName,
                icon: Icons.verified_user_outlined,
                color: state.permissionHealth.healthScore >= 80
                    ? AppColors.emerald
                    : AppColors.amber,
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),

        // Active Restrictions Summary
        Card(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Blocking Profile',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: BlockingModeType.values.map((mode) {
                    final selected = state.activeMode == mode;
                    return ChoiceChip(
                      label: Text(mode.label),
                      selected: selected,
                      onSelected: (_) => state.setBlockingMode(mode),
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.md),

        // AI Coach Recommendations
        Card(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'AI Focus Coach Insights',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    TextButton(
                      onPressed: () => onNavigate(4),
                      child: const Text('Open Coach'),
                    ),
                  ],
                ),
                ...recs
                    .take(2)
                    .map(
                      (r) => ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: const Icon(Icons.auto_awesome_outlined),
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
      ],
    );
  }
}

class _MetricTile extends StatelessWidget {
  const _MetricTile({
    required this.title,
    required this.value,
    required this.subtitle,
    required this.icon,
    required this.color,
  });

  final String title;
  final String value;
  final String subtitle;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: color, size: 22),
            const SizedBox(height: AppSpacing.sm),
            Text(
              value,
              style: theme.textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            Text(
              title,
              style: theme.textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            Text(
              subtitle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodySmall?.copyWith(
                color: AppColors.slate500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
