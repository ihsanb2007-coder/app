import 'package:material_ui/material_ui.dart';

import '../../core/models/wellbeing_models.dart';
import '../../core/state/app_state.dart';
import '../../core/theme/app_theme.dart';

class BlockerScreen extends StatefulWidget {
  const BlockerScreen({super.key, required this.state});

  final AppState state;

  @override
  State<BlockerScreen> createState() => _BlockerScreenState();
}

class _BlockerScreenState extends State<BlockerScreen> {
  String _searchQuery = '';
  final _domainController = TextEditingController();
  WebsiteRuleType _ruleType = WebsiteRuleType.denylist;

  @override
  void dispose() {
    _domainController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final health = widget.state.permissionHealth;
    final filteredApps = widget.state.appRestrictions
        .where(
          (a) =>
              a.displayName.toLowerCase().contains(_searchQuery.toLowerCase()),
        )
        .toList();

    return ListView(
      padding: const EdgeInsets.all(AppSpacing.md),
      children: [
        // Honest Platform Capability & Permission Banner
        Card(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      health.healthScore >= 80
                          ? Icons.verified_user
                          : Icons.warning_amber_rounded,
                      color: health.healthScore >= 80
                          ? AppColors.emerald
                          : AppColors.amber,
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Text(
                        'Blocking Engine (${health.platformName})',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    TextButton(
                      onPressed: widget.state.refreshPermissions,
                      child: const Text('Re-check'),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  health.reelsFeedBlockingSupported
                      ? 'Enable both Accessibility Service & Usage Access below so FOCUS HQ can detect YouTube Shorts, Instagram Reels, and daily app limits.'
                      : 'On ${health.platformName}, OS-level app/domain shielding is used where supported. In-app Reels/Shorts feed filtering is an Android-only capability.',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: AppColors.slate500,
                  ),
                ),
                if (health.reelsFeedBlockingSupported &&
                    (!health.accessibilityOrScreenTimeGranted ||
                        !health.usageAccessGranted ||
                        !health.overlayGranted ||
                        !health.batteryOptimizationExempt ||
                        !health.deviceAdminEnabled)) ...[
                  const SizedBox(height: AppSpacing.sm),
                  Wrap(
                    spacing: AppSpacing.sm,
                    runSpacing: AppSpacing.sm,
                    children: [
                      if (!health.accessibilityOrScreenTimeGranted)
                        FilledButton.tonalIcon(
                          onPressed: () => widget.state.openPermissionSettings(
                            'accessibility',
                          ),
                          icon: const Icon(Icons.accessibility_new, size: 18),
                          label: const Text('Accessibility'),
                        ),
                      if (!health.usageAccessGranted)
                        FilledButton.tonalIcon(
                          onPressed: () =>
                              widget.state.openPermissionSettings('usage'),
                          icon: const Icon(Icons.query_stats, size: 18),
                          label: const Text('Usage Access'),
                        ),
                      if (!health.overlayGranted)
                        FilledButton.tonalIcon(
                          onPressed: () =>
                              widget.state.openPermissionSettings('overlay'),
                          icon: const Icon(Icons.layers_outlined, size: 18),
                          label: const Text('Display Overlay'),
                        ),
                      if (!health.batteryOptimizationExempt)
                        FilledButton.tonalIcon(
                          onPressed: () =>
                              widget.state.openPermissionSettings('battery'),
                          icon: const Icon(Icons.battery_saver, size: 18),
                          label: const Text('Battery Exemption'),
                        ),
                      if (!health.deviceAdminEnabled)
                        FilledButton.tonalIcon(
                          onPressed: () => widget.state.openPermissionSettings(
                            'device_admin',
                          ),
                          icon: const Icon(
                            Icons.admin_panel_settings_outlined,
                            size: 18,
                          ),
                          label: const Text('Device Admin'),
                        ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.md),

        // App Blocker & Reels/Shorts Controls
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
                      'App & Reels/Shorts Blocker',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    TextButton.icon(
                      onPressed: widget.state.syncInstalledApps,
                      icon: const Icon(Icons.apps, size: 18),
                      label: const Text('Sync Apps'),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.sm),
                TextField(
                  decoration: const InputDecoration(
                    prefixIcon: Icon(Icons.search),
                    hintText: 'Search apps...',
                  ),
                  onChanged: (v) => setState(() => _searchQuery = v),
                ),
                const SizedBox(height: AppSpacing.sm),
                ...filteredApps.map(
                  (app) => Column(
                    children: [
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(
                          app.displayName,
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                        subtitle: Row(
                          children: [
                            Text('${app.category} • Limit: '),
                            DropdownButton<int?>(
                              value: app.dailyLimitMinutes,
                              isDense: true,
                              underline: const SizedBox.shrink(),
                              items: const [
                                DropdownMenuItem(
                                  value: null,
                                  child: Text('None'),
                                ),
                                DropdownMenuItem(
                                  value: 15,
                                  child: Text('15m/day'),
                                ),
                                DropdownMenuItem(
                                  value: 20,
                                  child: Text('20m/day'),
                                ),
                                DropdownMenuItem(
                                  value: 30,
                                  child: Text('30m/day'),
                                ),
                                DropdownMenuItem(
                                  value: 45,
                                  child: Text('45m/day'),
                                ),
                                DropdownMenuItem(
                                  value: 60,
                                  child: Text('60m/day'),
                                ),
                              ],
                              onChanged: (v) =>
                                  widget.state.updateAppDailyLimit(app.id, v),
                            ),
                          ],
                        ),
                        trailing: Switch(
                          value: app.isBlocked,
                          onChanged: (_) => widget.state.toggleAppBlock(app.id),
                        ),
                      ),
                      if (app.packageOrToken.contains('instagram') ||
                          app.packageOrToken.contains('youtube') ||
                          app.packageOrToken.contains('musically'))
                        Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.video_library_outlined,
                                size: 16,
                                color: AppColors.indigo,
                              ),
                              const SizedBox(width: 6),
                              const Expanded(
                                child: Text(
                                  'Block Reels / Shorts feed',
                                  style: TextStyle(fontSize: 13),
                                ),
                              ),
                              Switch(
                                value: app.blockReelsShorts,
                                onChanged: (_) =>
                                    widget.state.toggleReelsBlock(app.id),
                              ),
                            ],
                          ),
                        ),
                      const Divider(height: 1),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.md),

        // Website Blocker
        Card(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Website & Domain Blocker',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _domainController,
                        decoration: const InputDecoration(
                          hintText: 'e.g., instagram.com or news',
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    DropdownButton<WebsiteRuleType>(
                      value: _ruleType,
                      items: const [
                        DropdownMenuItem(
                          value: WebsiteRuleType.denylist,
                          child: Text('Block'),
                        ),
                        DropdownMenuItem(
                          value: WebsiteRuleType.allowlist,
                          child: Text('Allow'),
                        ),
                      ],
                      onChanged: (v) {
                        if (v != null) setState(() => _ruleType = v);
                      },
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    FilledButton(
                      onPressed: () {
                        widget.state.addWebsiteRule(
                          _domainController.text,
                          _ruleType,
                        );
                        _domainController.clear();
                      },
                      child: const Text('Add'),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.sm),
                ...widget.state.websiteRules.map(
                  (rule) => SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(rule.domainOrKeyword),
                    subtitle: Text(
                      '${rule.ruleType.name.toUpperCase()} • ${rule.category}',
                    ),
                    value: rule.isEnabled,
                    onChanged: (_) => widget.state.toggleWebsiteRule(rule.id),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.md),

        // Focus Automation Schedules
        Card(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Automated Schedules',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                ...widget.state.schedules.map(
                  (s) => SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(s.title),
                    subtitle: Text(
                      '${s.modeType.label} • ${_fmtMin(s.startMinuteOfDay)}–${_fmtMin(s.endMinuteOfDay)}${s.locationLabel != null ? ' • ${s.locationLabel}' : ''}',
                    ),
                    value: s.isEnabled,
                    onChanged: (_) => widget.state.toggleSchedule(s.id),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  String _fmtMin(int minuteOfDay) {
    final h = (minuteOfDay ~/ 60).toString().padLeft(2, '0');
    final m = (minuteOfDay % 60).toString().padLeft(2, '0');
    return '$h:$m';
  }
}
