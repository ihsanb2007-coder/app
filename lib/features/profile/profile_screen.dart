import 'package:material_ui/material_ui.dart';

import '../../core/services/app_updater_service.dart';
import '../../core/state/app_state.dart';
import '../../core/theme/app_theme.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key, required this.state});

  final AppState state;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final health = state.permissionHealth;

    return ListView(
      padding: const EdgeInsets.all(AppSpacing.md),
      children: [
        Card(
          child: ListTile(
            leading: const CircleAvatar(child: Icon(Icons.person_outline)),
            title: Text(
              state.displayName,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            subtitle: Text(
              'Level ${state.currentLevel} • ${state.totalXp} XP • ${state.currentStreak} day streak',
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.md),

        // Appearance
        Card(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Appearance',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                SegmentedButton<ThemeMode>(
                  segments: const [
                    ButtonSegment(
                      value: ThemeMode.system,
                      label: Text('System'),
                    ),
                    ButtonSegment(value: ThemeMode.light, label: Text('Light')),
                    ButtonSegment(value: ThemeMode.dark, label: Text('Dark')),
                  ],
                  selected: {state.themeMode},
                  onSelectionChanged: (s) => state.setThemeMode(s.first),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.md),

        // Permission Health Monitor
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
                      'Permission Health Monitor',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      '${health.healthScore}%',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.sm),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Usage Access / Screen Time'),
                  trailing: Text(
                    health.usageAccessGranted ? 'Granted' : 'Needs Setup',
                  ),
                  onTap: () => state.openPermissionSettings('usage'),
                ),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text(
                    'Blocking Service (Accessibility / Shield)',
                  ),
                  trailing: Text(
                    health.accessibilityOrScreenTimeGranted
                        ? 'Active'
                        : 'Needs Setup',
                  ),
                  onTap: () => state.openPermissionSettings('accessibility'),
                ),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Notification Triage'),
                  subtitle: Text(
                    health.notificationTriageSupported
                        ? 'On-device priority filtering supported'
                        : 'Unavailable on this OS; quiet-hour reminders used',
                  ),
                  trailing: Switch(
                    value: state.quietHoursEnabled,
                    onChanged: state.toggleQuietHours,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.md),

        // Privacy Centre
        Card(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Privacy Centre',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Cloud Sync (Supabase)'),
                  value: state.consents.cloudSyncEnabled,
                  onChanged: (v) => state.updateConsents(
                    state.consents.copyWith(cloudSyncEnabled: v),
                  ),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Multiplayer Leaderboard Visibility'),
                  value: state.consents.multiplayerVisible,
                  onChanged: (v) => state.updateConsents(
                    state.consents.copyWith(multiplayerVisible: v),
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.sm,
                  children: [
                    OutlinedButton.icon(
                      onPressed: () {
                        final json = state.exportAllDataJson();
                        showDialog(
                          context: context,
                          builder: (ctx) => AlertDialog(
                            title: const Text('Personal Data Export (JSON)'),
                            content: SingleChildScrollView(
                              child: SelectableText(
                                json,
                                style: const TextStyle(
                                  fontFamily: 'monospace',
                                  fontSize: 12,
                                ),
                              ),
                            ),
                            actions: [
                              TextButton(
                                onPressed: () => Navigator.pop(ctx),
                                child: const Text('Close'),
                              ),
                            ],
                          ),
                        );
                      },
                      icon: const Icon(Icons.download_outlined),
                      label: const Text('Export My Data'),
                    ),
                    OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.rose,
                      ),
                      onPressed: () async {
                        final ok = await showDialog<bool>(
                          context: context,
                          builder: (ctx) => AlertDialog(
                            title: const Text('Delete All Data?'),
                            content: const Text(
                              'This permanently erases all local sessions, tasks, mood notes, and resets your profile.',
                            ),
                            actions: [
                              TextButton(
                                onPressed: () => Navigator.pop(ctx, false),
                                child: const Text('Cancel'),
                              ),
                              FilledButton(
                                style: FilledButton.styleFrom(
                                  backgroundColor: AppColors.rose,
                                ),
                                onPressed: () => Navigator.pop(ctx, true),
                                child: const Text('Delete'),
                              ),
                            ],
                          ),
                        );
                        if (ok == true) {
                          await state.deleteAllLocalData();
                        }
                      },
                      icon: const Icon(Icons.delete_outline),
                      label: const Text('Delete Account Data'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        const _AppUpdatesCard(),
      ],
    );
  }
}

class _AppUpdatesCard extends StatefulWidget {
  const _AppUpdatesCard();

  @override
  State<_AppUpdatesCard> createState() => _AppUpdatesCardState();
}

class _AppUpdatesCardState extends State<_AppUpdatesCard> {
  final _updater = AppUpdaterService();
  bool _checking = false;
  bool _installing = false;
  AppUpdateInfo? _info;
  String? _statusMessage;

  Future<void> _check() async {
    setState(() {
      _checking = true;
      _statusMessage = null;
    });
    final info = await _updater.checkForUpdates();
    if (!mounted) return;
    setState(() {
      _checking = false;
      _info = info;
      _statusMessage = info.hasUpdate
          ? 'New version ${info.latestVersion} available!'
          : 'You are on the latest version (${AppUpdaterService.currentVersion}).';
    });
  }

  Future<void> _install() async {
    final url = _info?.apkDownloadUrl;
    if (url == null) return;
    setState(() => _installing = true);
    final ok = await _updater.downloadAndInstallApk(url);
    if (!mounted) return;
    setState(() {
      _installing = false;
      _statusMessage = ok
          ? 'Installer launched!'
          : 'Allow "Install unknown apps" in Settings and tap Update again.';
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'App Updates',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  'v${AppUpdaterService.currentVersion}',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: AppColors.slate500,
                  ),
                ),
              ],
            ),
            if (_statusMessage != null) ...[
              const SizedBox(height: AppSpacing.xs),
              Text(_statusMessage!, style: theme.textTheme.bodySmall),
            ],
            const SizedBox(height: AppSpacing.sm),
            Wrap(
              spacing: AppSpacing.sm,
              children: [
                FilledButton.icon(
                  onPressed: _checking ? null : _check,
                  icon: const Icon(Icons.system_update_outlined),
                  label: Text(_checking ? 'Checking...' : 'Check for Updates'),
                ),
                if (_info?.hasUpdate == true)
                  OutlinedButton.icon(
                    onPressed: _installing ? null : _install,
                    icon: const Icon(Icons.download_for_offline_outlined),
                    label: Text(
                      _installing ? 'Downloading...' : 'Install Update',
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
