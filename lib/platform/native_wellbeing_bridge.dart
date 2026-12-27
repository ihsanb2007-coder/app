import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../core/models/wellbeing_models.dart';

/// Platform channel bridge to native Android (Kotlin) and iOS (Swift) wellbeing engines.
/// On Web or unsupported hosts, returns honest platform capability metadata without faking OS locks.
class NativeWellbeingBridge {
  static const MethodChannel _channel = MethodChannel(
    'com.focushq.app/wellbeing',
  );

  Future<PermissionHealth> checkPermissionHealth() async {
    if (kIsWeb) {
      return const PermissionHealth(
        platformName: 'Web Companion',
        usageAccessGranted: false,
        accessibilityOrScreenTimeGranted: false,
        overlayOrShieldSupported: false,
        notificationTriageSupported: false,
        notificationTriageGranted: false,
        reelsFeedBlockingSupported: false,
      );
    }

    try {
      final result = await _channel.invokeMapMethod<String, dynamic>(
        'checkPermissions',
      );
      if (result != null) {
        return PermissionHealth(
          platformName: (result['platformName'] as String?) ?? 'Mobile',
          usageAccessGranted: (result['usageAccessGranted'] as bool?) ?? false,
          accessibilityOrScreenTimeGranted:
              (result['accessibilityOrScreenTimeGranted'] as bool?) ?? false,
          overlayOrShieldSupported:
              (result['overlayOrShieldSupported'] as bool?) ?? false,
          overlayGranted: (result['overlayGranted'] as bool?) ?? false,
          batteryOptimizationExempt:
              (result['batteryOptimizationExempt'] as bool?) ?? false,
          deviceAdminEnabled: (result['deviceAdminEnabled'] as bool?) ?? false,
          notificationTriageSupported:
              (result['notificationTriageSupported'] as bool?) ?? false,
          notificationTriageGranted:
              (result['notificationTriageGranted'] as bool?) ?? false,
          reelsFeedBlockingSupported:
              (result['reelsFeedBlockingSupported'] as bool?) ?? false,
        );
      }
    } on MissingPluginException {
      // Fall through to honest platform defaults during tests or desktop runs
    }

    final isIos = defaultTargetPlatform == TargetPlatform.iOS;
    return PermissionHealth(
      platformName: isIos ? 'iOS (Screen Time API)' : 'Android',
      usageAccessGranted: false,
      accessibilityOrScreenTimeGranted: false,
      overlayOrShieldSupported: true,
      notificationTriageSupported: !isIos,
      notificationTriageGranted: false,
      reelsFeedBlockingSupported: !isIos,
    );
  }

  Future<bool> applyBlockingRules({
    required BlockingModeType mode,
    required List<AppRestriction> apps,
    required List<WebsiteRule> websites,
    required bool strictMode,
  }) async {
    if (kIsWeb) return false;
    try {
      final ok = await _channel.invokeMethod<bool>('applyBlockingRules', {
        'mode': mode.name,
        'strictMode': strictMode,
        'blockedPackages': apps
            .where((a) => a.isBlocked)
            .map((a) => a.packageOrToken)
            .toList(),
        'reelsBlockedPackages': apps
            .where((a) => a.blockReelsShorts)
            .map((a) => a.packageOrToken)
            .toList(),
        'deniedDomains': websites
            .where((w) => w.isEnabled && w.ruleType == WebsiteRuleType.denylist)
            .map((w) => w.domainOrKeyword)
            .toList(),
        'dailyLimits': {
          for (final a in apps)
            if (a.dailyLimitMinutes != null)
              a.packageOrToken: a.dailyLimitMinutes!,
        },
      });
      return ok ?? false;
    } on MissingPluginException {
      return false;
    }
  }

  Future<void> openPermissionSettings(String permissionType) async {
    if (kIsWeb) return;
    try {
      await _channel.invokeMethod<void>('openPermissionSettings', {
        'permissionType': permissionType,
      });
    } on MissingPluginException {
      // Ignored in test/web environments
    }
  }

  Future<List<AppUsageSummary>> getRealAppUsage() async {
    if (kIsWeb) return const [];
    try {
      final raw = await _channel.invokeListMethod<dynamic>('getRealAppUsage');
      if (raw == null) return const [];
      return raw.map((item) {
        final m = Map<String, dynamic>.from(item as Map);
        return AppUsageSummary(
          packageOrToken: (m['packageName'] as String?) ?? '',
          displayName: (m['displayName'] as String?) ?? 'App',
          category: 'Device Usage',
          usageMinutes: (m['usageMinutes'] as num?)?.toInt() ?? 0,
          launchCount: 0,
          blockedAttempts: 0,
          isVerifiedMeasurement: true,
        );
      }).toList();
    } on MissingPluginException {
      return const [];
    }
  }

  Future<List<AppRestriction>> getInstalledApps() async {
    if (kIsWeb) return const [];
    try {
      final raw = await _channel.invokeListMethod<dynamic>('getInstalledApps');
      if (raw == null) return const [];
      return raw.map((item) {
        final m = Map<String, dynamic>.from(item as Map);
        final pkg = (m['packageName'] as String?) ?? '';
        final name = (m['displayName'] as String?) ?? pkg;
        return AppRestriction(
          id: 'app_$pkg',
          packageOrToken: pkg,
          displayName: name,
          category: 'Installed',
          isBlocked: false,
        );
      }).toList();
    } on MissingPluginException {
      return const [];
    }
  }
}
