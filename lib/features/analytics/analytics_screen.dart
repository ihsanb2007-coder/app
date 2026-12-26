import 'package:material_ui/material_ui.dart';

import '../../core/state/app_state.dart';
import '../../core/theme/app_theme.dart';

class AnalyticsScreen extends StatelessWidget {
  const AnalyticsScreen({super.key, required this.state});

  final AppState state;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final usage = state.usageSummaries;
    final totalScreenMin = usage.fold<int>(0, (sum, u) => sum + u.usageMinutes);
    final totalBlockedAttempts = usage.fold<int>(
      0,
      (sum, u) => sum + u.blockedAttempts,
    );

    return ListView(
      padding: const EdgeInsets.all(AppSpacing.md),
      children: [
        Row(
          children: [
            Expanded(
              child: _StatCard(
                label: 'Tracked Screen Time',
                value: '${totalScreenMin}m',
                caption: 'Sample / OS-dependent',
                color: AppColors.indigo,
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: _StatCard(
                label: 'Focus Time Today',
                value: '${state.todayFocusedMinutes}m',
                caption: 'Verified sessions',
                color: AppColors.emerald,
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: _StatCard(
                label: 'Blocks Enforced',
                value: '$totalBlockedAttempts',
                caption: 'Distractions stopped',
                color: AppColors.amber,
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),

        // Custom Bar Chart: Focus vs Distraction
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
                      'App Usage Breakdown',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    TextButton.icon(
                      onPressed: state.permissionHealth.usageAccessGranted
                          ? state.refreshRealUsage
                          : () => state.openPermissionSettings('usage'),
                      icon: Icon(
                        state.permissionHealth.usageAccessGranted
                            ? Icons.refresh
                            : Icons.settings_outlined,
                        size: 18,
                      ),
                      label: Text(
                        state.permissionHealth.usageAccessGranted
                            ? 'Refresh'
                            : 'Grant Access',
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  state.permissionHealth.usageAccessGranted
                      ? 'Showing real today\'s device foreground usage from Android UsageStatsManager.'
                      : 'Grant Usage Access in Android Settings to view your real phone app usage.',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: AppColors.slate500,
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                ...usage.map((u) {
                  final ratio = totalScreenMin == 0
                      ? 0.0
                      : u.usageMinutes / totalScreenMin;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              '${u.displayName} (${u.category})',
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            Text(
                              '${u.usageMinutes}m • ${u.launchCount} launches • ${u.blockedAttempts} blocked',
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(6),
                          child: LinearProgressIndicator(
                            value: ratio,
                            minHeight: 8,
                            color: u.category == 'Productivity'
                                ? AppColors.emerald
                                : AppColors.indigo,
                          ),
                        ),
                      ],
                    ),
                  );
                }),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.label,
    required this.value,
    required this.caption,
    required this.color,
  });

  final String label;
  final String value;
  final String caption;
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
            Text(
              value,
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w700,
                color: color,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: theme.textTheme.bodySmall?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            Text(
              caption,
              style: theme.textTheme.labelSmall?.copyWith(
                color: AppColors.slate500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
