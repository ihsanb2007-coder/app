enum BlockingModeType {
  light('Light Mode', 'Gentle nudges & soft limits'),
  normal('Normal Mode', 'Balanced app & site blocking'),
  strict('Strict Mode', 'Locked sessions with delayed exit'),
  deepWork('Deep Work', 'Zero social & distraction apps'),
  study('Study Mode', 'Only study apps & allowlisted sites'),
  digitalDetox('Digital Detox', 'Reels, Shorts & feeds blocked'),
  custom('Custom Mode', 'User-defined rules');

  const BlockingModeType(this.label, this.description);
  final String label;
  final String description;
}

enum FocusTimerType {
  pomodoro('Pomodoro', 25),
  deepWork('Deep Work', 50),
  study('Study Timer', 45),
  customCountdown('Custom', 30),
  stopwatch('Stopwatch', 0);

  const FocusTimerType(this.label, this.defaultMinutes);
  final String label;
  final int defaultMinutes;
}

enum SessionStatus { active, paused, completed, aborted, recovered }

enum TaskPriority { low, medium, high, urgent }

enum WebsiteRuleType { denylist, allowlist, category }

class FocusSession {
  const FocusSession({
    required this.id,
    required this.timerType,
    required this.plannedDurationSeconds,
    required this.actualDurationSeconds,
    required this.strictMode,
    required this.status,
    required this.startedAtUtc,
    this.targetEndAtUtc,
    this.endedAtUtc,
    this.notes,
    this.xpAwarded = 0,
  });

  final String id;
  final FocusTimerType timerType;
  final int plannedDurationSeconds;
  final int actualDurationSeconds;
  final bool strictMode;
  final SessionStatus status;
  final DateTime startedAtUtc;
  final DateTime? targetEndAtUtc;
  final DateTime? endedAtUtc;
  final String? notes;
  final int xpAwarded;

  FocusSession copyWith({
    int? actualDurationSeconds,
    SessionStatus? status,
    DateTime? targetEndAtUtc,
    DateTime? endedAtUtc,
    String? notes,
    int? xpAwarded,
  }) {
    return FocusSession(
      id: id,
      timerType: timerType,
      plannedDurationSeconds: plannedDurationSeconds,
      actualDurationSeconds:
          actualDurationSeconds ?? this.actualDurationSeconds,
      strictMode: strictMode,
      status: status ?? this.status,
      startedAtUtc: startedAtUtc,
      targetEndAtUtc: targetEndAtUtc ?? this.targetEndAtUtc,
      endedAtUtc: endedAtUtc ?? this.endedAtUtc,
      notes: notes ?? this.notes,
      xpAwarded: xpAwarded ?? this.xpAwarded,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'timerType': timerType.name,
    'plannedDurationSeconds': plannedDurationSeconds,
    'actualDurationSeconds': actualDurationSeconds,
    'strictMode': strictMode,
    'status': status.name,
    'startedAtUtc': startedAtUtc.toIso8601String(),
    'targetEndAtUtc': targetEndAtUtc?.toIso8601String(),
    'endedAtUtc': endedAtUtc?.toIso8601String(),
    'notes': notes,
    'xpAwarded': xpAwarded,
  };

  factory FocusSession.fromJson(Map<String, dynamic> json) {
    return FocusSession(
      id: json['id'] as String,
      timerType: FocusTimerType.values.byName(json['timerType'] as String),
      plannedDurationSeconds: json['plannedDurationSeconds'] as int,
      actualDurationSeconds: json['actualDurationSeconds'] as int,
      strictMode: json['strictMode'] as bool,
      status: SessionStatus.values.byName(json['status'] as String),
      startedAtUtc: DateTime.parse(json['startedAtUtc'] as String).toUtc(),
      targetEndAtUtc: json['targetEndAtUtc'] != null
          ? DateTime.parse(json['targetEndAtUtc'] as String).toUtc()
          : null,
      endedAtUtc: json['endedAtUtc'] != null
          ? DateTime.parse(json['endedAtUtc'] as String).toUtc()
          : null,
      notes: json['notes'] as String?,
      xpAwarded: (json['xpAwarded'] as int?) ?? 0,
    );
  }
}

class AppRestriction {
  const AppRestriction({
    required this.id,
    required this.packageOrToken,
    required this.displayName,
    required this.category,
    required this.isBlocked,
    this.dailyLimitMinutes,
    this.weeklyLimitMinutes,
    this.blockReelsShorts = false,
    this.weekdayOnly = false,
    this.weekendOnly = false,
  });

  final String id;
  final String packageOrToken;
  final String displayName;
  final String category;
  final bool isBlocked;
  final int? dailyLimitMinutes;
  final int? weeklyLimitMinutes;
  final bool blockReelsShorts;
  final bool weekdayOnly;
  final bool weekendOnly;

  AppRestriction copyWith({
    bool? isBlocked,
    int? dailyLimitMinutes,
    int? weeklyLimitMinutes,
    bool? blockReelsShorts,
    bool? weekdayOnly,
    bool? weekendOnly,
  }) {
    return AppRestriction(
      id: id,
      packageOrToken: packageOrToken,
      displayName: displayName,
      category: category,
      isBlocked: isBlocked ?? this.isBlocked,
      dailyLimitMinutes: dailyLimitMinutes ?? this.dailyLimitMinutes,
      weeklyLimitMinutes: weeklyLimitMinutes ?? this.weeklyLimitMinutes,
      blockReelsShorts: blockReelsShorts ?? this.blockReelsShorts,
      weekdayOnly: weekdayOnly ?? this.weekdayOnly,
      weekendOnly: weekendOnly ?? this.weekendOnly,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'packageOrToken': packageOrToken,
    'displayName': displayName,
    'category': category,
    'isBlocked': isBlocked,
    'dailyLimitMinutes': dailyLimitMinutes,
    'weeklyLimitMinutes': weeklyLimitMinutes,
    'blockReelsShorts': blockReelsShorts,
    'weekdayOnly': weekdayOnly,
    'weekendOnly': weekendOnly,
  };

  factory AppRestriction.fromJson(Map<String, dynamic> json) {
    return AppRestriction(
      id: json['id'] as String,
      packageOrToken: json['packageOrToken'] as String,
      displayName: json['displayName'] as String,
      category: json['category'] as String,
      isBlocked: json['isBlocked'] as bool,
      dailyLimitMinutes: json['dailyLimitMinutes'] as int?,
      weeklyLimitMinutes: json['weeklyLimitMinutes'] as int?,
      blockReelsShorts: (json['blockReelsShorts'] as bool?) ?? false,
      weekdayOnly: (json['weekdayOnly'] as bool?) ?? false,
      weekendOnly: (json['weekendOnly'] as bool?) ?? false,
    );
  }
}

class WebsiteRule {
  const WebsiteRule({
    required this.id,
    required this.domainOrKeyword,
    required this.ruleType,
    required this.category,
    this.activeDuringFocusOnly = false,
    this.isEnabled = true,
  });

  final String id;
  final String domainOrKeyword;
  final WebsiteRuleType ruleType;
  final String category;
  final bool activeDuringFocusOnly;
  final bool isEnabled;

  WebsiteRule copyWith({bool? isEnabled, bool? activeDuringFocusOnly}) {
    return WebsiteRule(
      id: id,
      domainOrKeyword: domainOrKeyword,
      ruleType: ruleType,
      category: category,
      activeDuringFocusOnly:
          activeDuringFocusOnly ?? this.activeDuringFocusOnly,
      isEnabled: isEnabled ?? this.isEnabled,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'domainOrKeyword': domainOrKeyword,
    'ruleType': ruleType.name,
    'category': category,
    'activeDuringFocusOnly': activeDuringFocusOnly,
    'isEnabled': isEnabled,
  };

  factory WebsiteRule.fromJson(Map<String, dynamic> json) {
    return WebsiteRule(
      id: json['id'] as String,
      domainOrKeyword: json['domainOrKeyword'] as String,
      ruleType: WebsiteRuleType.values.byName(json['ruleType'] as String),
      category: json['category'] as String,
      activeDuringFocusOnly: (json['activeDuringFocusOnly'] as bool?) ?? false,
      isEnabled: (json['isEnabled'] as bool?) ?? true,
    );
  }
}

class FocusSchedule {
  const FocusSchedule({
    required this.id,
    required this.title,
    required this.modeType,
    required this.startMinuteOfDay,
    required this.endMinuteOfDay,
    required this.daysOfWeek,
    this.locationLabel,
    this.isEnabled = true,
  });

  final String id;
  final String title;
  final BlockingModeType modeType;
  final int startMinuteOfDay;
  final int endMinuteOfDay;
  final List<int> daysOfWeek; // 1 = Mon .. 7 = Sun
  final String? locationLabel;
  final bool isEnabled;

  FocusSchedule copyWith({bool? isEnabled}) {
    return FocusSchedule(
      id: id,
      title: title,
      modeType: modeType,
      startMinuteOfDay: startMinuteOfDay,
      endMinuteOfDay: endMinuteOfDay,
      daysOfWeek: daysOfWeek,
      locationLabel: locationLabel,
      isEnabled: isEnabled ?? this.isEnabled,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'modeType': modeType.name,
    'startMinuteOfDay': startMinuteOfDay,
    'endMinuteOfDay': endMinuteOfDay,
    'daysOfWeek': daysOfWeek,
    'locationLabel': locationLabel,
    'isEnabled': isEnabled,
  };

  factory FocusSchedule.fromJson(Map<String, dynamic> json) {
    return FocusSchedule(
      id: json['id'] as String,
      title: json['title'] as String,
      modeType: BlockingModeType.values.byName(json['modeType'] as String),
      startMinuteOfDay: json['startMinuteOfDay'] as int,
      endMinuteOfDay: json['endMinuteOfDay'] as int,
      daysOfWeek: (json['daysOfWeek'] as List).cast<int>(),
      locationLabel: json['locationLabel'] as String?,
      isEnabled: (json['isEnabled'] as bool?) ?? true,
    );
  }
}

class PlannerTask {
  const PlannerTask({
    required this.id,
    required this.title,
    required this.priority,
    required this.estimatedMinutes,
    this.scheduledTimeLabel,
    this.isCompleted = false,
  });

  final String id;
  final String title;
  final TaskPriority priority;
  final int estimatedMinutes;
  final String? scheduledTimeLabel;
  final bool isCompleted;

  PlannerTask copyWith({bool? isCompleted}) {
    return PlannerTask(
      id: id,
      title: title,
      priority: priority,
      estimatedMinutes: estimatedMinutes,
      scheduledTimeLabel: scheduledTimeLabel,
      isCompleted: isCompleted ?? this.isCompleted,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'priority': priority.name,
    'estimatedMinutes': estimatedMinutes,
    'scheduledTimeLabel': scheduledTimeLabel,
    'isCompleted': isCompleted,
  };

  factory PlannerTask.fromJson(Map<String, dynamic> json) {
    return PlannerTask(
      id: json['id'] as String,
      title: json['title'] as String,
      priority: TaskPriority.values.byName(json['priority'] as String),
      estimatedMinutes: json['estimatedMinutes'] as int,
      scheduledTimeLabel: json['scheduledTimeLabel'] as String?,
      isCompleted: (json['isCompleted'] as bool?) ?? false,
    );
  }
}

class MoodEntry {
  const MoodEntry({
    required this.id,
    required this.dateIso,
    required this.moodScore,
    required this.stressScore,
    required this.energyScore,
    this.note,
  });

  final String id;
  final String dateIso;
  final int moodScore;
  final int stressScore;
  final int energyScore;
  final String? note;

  Map<String, dynamic> toJson() => {
    'id': id,
    'dateIso': dateIso,
    'moodScore': moodScore,
    'stressScore': stressScore,
    'energyScore': energyScore,
    'note': note,
  };

  factory MoodEntry.fromJson(Map<String, dynamic> json) {
    return MoodEntry(
      id: json['id'] as String,
      dateIso: json['dateIso'] as String,
      moodScore: json['moodScore'] as int,
      stressScore: json['stressScore'] as int,
      energyScore: json['energyScore'] as int,
      note: json['note'] as String?,
    );
  }
}

class AppUsageSummary {
  const AppUsageSummary({
    required this.packageOrToken,
    required this.displayName,
    required this.category,
    required this.usageMinutes,
    required this.launchCount,
    required this.blockedAttempts,
    required this.isVerifiedMeasurement,
  });

  final String packageOrToken;
  final String displayName;
  final String category;
  final int usageMinutes;
  final int launchCount;
  final int blockedAttempts;
  final bool isVerifiedMeasurement;
}

class FocusRoom {
  const FocusRoom({
    required this.id,
    required this.name,
    required this.topic,
    required this.inviteCode,
    required this.activeMembers,
    required this.isPublic,
    this.joined = false,
  });

  final String id;
  final String name;
  final String topic;
  final String inviteCode;
  final int activeMembers;
  final bool isPublic;
  final bool joined;

  FocusRoom copyWith({bool? joined, int? activeMembers}) {
    return FocusRoom(
      id: id,
      name: name,
      topic: topic,
      inviteCode: inviteCode,
      activeMembers: activeMembers ?? this.activeMembers,
      isPublic: isPublic,
      joined: joined ?? this.joined,
    );
  }
}

class UserConsents {
  const UserConsents({
    this.aiCoachingEnabled = false,
    this.cloudSyncEnabled = true,
    this.multiplayerVisible = false,
    this.notificationTriageEnabled = false,
  });

  final bool aiCoachingEnabled;
  final bool cloudSyncEnabled;
  final bool multiplayerVisible;
  final bool notificationTriageEnabled;

  UserConsents copyWith({
    bool? aiCoachingEnabled,
    bool? cloudSyncEnabled,
    bool? multiplayerVisible,
    bool? notificationTriageEnabled,
  }) {
    return UserConsents(
      aiCoachingEnabled: aiCoachingEnabled ?? this.aiCoachingEnabled,
      cloudSyncEnabled: cloudSyncEnabled ?? this.cloudSyncEnabled,
      multiplayerVisible: multiplayerVisible ?? this.multiplayerVisible,
      notificationTriageEnabled:
          notificationTriageEnabled ?? this.notificationTriageEnabled,
    );
  }

  Map<String, dynamic> toJson() => {
    'aiCoachingEnabled': aiCoachingEnabled,
    'cloudSyncEnabled': cloudSyncEnabled,
    'multiplayerVisible': multiplayerVisible,
    'notificationTriageEnabled': notificationTriageEnabled,
  };

  factory UserConsents.fromJson(Map<String, dynamic> json) {
    return UserConsents(
      aiCoachingEnabled: (json['aiCoachingEnabled'] as bool?) ?? false,
      cloudSyncEnabled: (json['cloudSyncEnabled'] as bool?) ?? true,
      multiplayerVisible: (json['multiplayerVisible'] as bool?) ?? false,
      notificationTriageEnabled:
          (json['notificationTriageEnabled'] as bool?) ?? false,
    );
  }
}

class PermissionHealth {
  const PermissionHealth({
    required this.platformName,
    required this.usageAccessGranted,
    required this.accessibilityOrScreenTimeGranted,
    required this.overlayOrShieldSupported,
    this.overlayGranted = false,
    this.batteryOptimizationExempt = false,
    this.deviceAdminEnabled = false,
    required this.notificationTriageSupported,
    required this.notificationTriageGranted,
    required this.reelsFeedBlockingSupported,
  });

  final String platformName;
  final bool usageAccessGranted;
  final bool accessibilityOrScreenTimeGranted;
  final bool overlayOrShieldSupported;
  final bool overlayGranted;
  final bool batteryOptimizationExempt;
  final bool deviceAdminEnabled;
  final bool notificationTriageSupported;
  final bool notificationTriageGranted;
  final bool reelsFeedBlockingSupported;

  int get healthScore {
    int score = 0;
    if (usageAccessGranted) score += 25;
    if (accessibilityOrScreenTimeGranted) score += 30;
    if (!overlayOrShieldSupported || overlayGranted) score += 20;
    if (!reelsFeedBlockingSupported || batteryOptimizationExempt) score += 15;
    if (!reelsFeedBlockingSupported || deviceAdminEnabled) score += 10;
    return score;
  }
}

class AiRecommendation {
  const AiRecommendation({
    required this.id,
    required this.category,
    required this.title,
    required this.summary,
    this.suggestedMinutes,
  });

  final String id;
  final String category;
  final String title;
  final String summary;
  final int? suggestedMinutes;
}

class McpServerConfig {
  const McpServerConfig({
    required this.id,
    required this.name,
    required this.endpointUrl,
    this.isEnabled = true,
    this.lastStatus = 'Not tested',
  });

  final String id;
  final String name;
  final String endpointUrl;
  final bool isEnabled;
  final String lastStatus;

  McpServerConfig copyWith({bool? isEnabled, String? lastStatus}) {
    return McpServerConfig(
      id: id,
      name: name,
      endpointUrl: endpointUrl,
      isEnabled: isEnabled ?? this.isEnabled,
      lastStatus: lastStatus ?? this.lastStatus,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'endpointUrl': endpointUrl,
    'isEnabled': isEnabled,
    'lastStatus': lastStatus,
  };

  factory McpServerConfig.fromJson(Map<String, dynamic> json) {
    return McpServerConfig(
      id: json['id'] as String,
      name: json['name'] as String,
      endpointUrl: json['endpointUrl'] as String,
      isEnabled: (json['isEnabled'] as bool?) ?? true,
      lastStatus: (json['lastStatus'] as String?) ?? 'Not tested',
    );
  }
}

class ExternalConnector {
  const ExternalConnector({
    required this.id,
    required this.name,
    required this.description,
    this.isConnected = false,
  });

  final String id;
  final String name;
  final String description;
  final bool isConnected;

  ExternalConnector copyWith({bool? isConnected}) {
    return ExternalConnector(
      id: id,
      name: name,
      description: description,
      isConnected: isConnected ?? this.isConnected,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'description': description,
    'isConnected': isConnected,
  };

  factory ExternalConnector.fromJson(Map<String, dynamic> json) {
    return ExternalConnector(
      id: json['id'] as String,
      name: json['name'] as String,
      description: json['description'] as String,
      isConnected: (json['isConnected'] as bool?) ?? false,
    );
  }
}
