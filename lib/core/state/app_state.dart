import 'dart:async';
import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

import '../../platform/native_wellbeing_bridge.dart';
import '../models/wellbeing_models.dart';
import '../services/mcp_connector_service.dart';
import '../services/wellbeing_engine.dart';

class AppState extends ChangeNotifier {
  AppState({NativeWellbeingBridge? bridge})
    : _bridge = bridge ?? NativeWellbeingBridge();

  final NativeWellbeingBridge _bridge;
  final Uuid _uuid = const Uuid();

  static const _storageKey = 'focushq_state_v1';

  bool _initialized = false;
  bool get initialized => _initialized;

  ThemeMode _themeMode = ThemeMode.system;
  ThemeMode get themeMode => _themeMode;

  String _displayName = 'Focus Explorer';
  String get displayName => _displayName;

  int _dailyGoalMinutes = 120;
  int get dailyGoalMinutes => _dailyGoalMinutes;

  BlockingModeType _activeMode = BlockingModeType.normal;
  BlockingModeType get activeMode => _activeMode;

  bool _strictModeEnabled = false;
  bool get strictModeEnabled => _strictModeEnabled;

  int _totalXp = 120;
  int get totalXp => _totalXp;
  int get currentLevel => WellbeingEngine.levelFromXp(_totalXp);

  int _dailyXpEarned = 0;
  int _currentStreak = 3;
  int get currentStreak => _currentStreak;
  String? _lastQualifiedDateIso;

  FocusSession? _activeSession;
  FocusSession? get activeSession => _activeSession;
  int _remainingSeconds = 0;
  int get remainingSeconds => _remainingSeconds;
  Timer? _ticker;

  List<FocusSession> _sessionHistory = [];
  List<FocusSession> get sessionHistory => List.unmodifiable(_sessionHistory);

  List<AppRestriction> _appRestrictions = [];
  List<AppRestriction> get appRestrictions =>
      List.unmodifiable(_appRestrictions);

  List<WebsiteRule> _websiteRules = [];
  List<WebsiteRule> get websiteRules => List.unmodifiable(_websiteRules);

  List<FocusSchedule> _schedules = [];
  List<FocusSchedule> get schedules => List.unmodifiable(_schedules);

  List<PlannerTask> _tasks = [];
  List<PlannerTask> get tasks => List.unmodifiable(_tasks);

  List<MoodEntry> _moodEntries = [];
  List<MoodEntry> get moodEntries => List.unmodifiable(_moodEntries);

  List<AppUsageSummary> _usageSummaries = [];
  List<AppUsageSummary> get usageSummaries =>
      List.unmodifiable(_usageSummaries);

  List<FocusRoom> _focusRooms = [];
  List<FocusRoom> get focusRooms => List.unmodifiable(_focusRooms);

  UserConsents _consents = const UserConsents(aiCoachingEnabled: true);
  UserConsents get consents => _consents;

  PermissionHealth _permissionHealth = const PermissionHealth(
    platformName: 'Loading...',
    usageAccessGranted: false,
    accessibilityOrScreenTimeGranted: false,
    overlayOrShieldSupported: true,
    notificationTriageSupported: true,
    notificationTriageGranted: false,
    reelsFeedBlockingSupported: true,
  );
  PermissionHealth get permissionHealth => _permissionHealth;

  bool _quietHoursEnabled = true;
  bool get quietHoursEnabled => _quietHoursEnabled;

  String _focusSound = 'Rain (Lo-Fi)';
  String get focusSound => _focusSound;

  final McpConnectorService _mcpService = McpConnectorService();

  List<McpServerConfig> _mcpServers = [];
  List<McpServerConfig> get mcpServers => List.unmodifiable(_mcpServers);

  List<ExternalConnector> _externalConnectors = [];
  List<ExternalConnector> get externalConnectors =>
      List.unmodifiable(_externalConnectors);

  List<String> get unlockedBadges {
    final badges = <String>['Early Adopter'];
    if (_sessionHistory.any((s) => s.status == SessionStatus.completed)) {
      badges.add('First Focus Complete');
    }
    if (_currentStreak >= 3) badges.add('3-Day Streak');
    if (_totalXp >= 200) badges.add('Deep Worker');
    if (_moodEntries.isNotEmpty) badges.add('Mindful Check-in');
    return badges;
  }

  final List<String> _auditLog = [];
  List<String> get auditLog => List.unmodifiable(_auditLog);

  Future<void> init() async {
    if (_initialized) return;
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_storageKey);
    if (raw != null) {
      _restoreFromJson(jsonDecode(raw) as Map<String, dynamic>);
    } else {
      _seedInitialData();
    }

    _permissionHealth = await _bridge.checkPermissionHealth();
    _syncNativeRules();
    if (_permissionHealth.usageAccessGranted) {
      await refreshRealUsage();
    }

    // Recover interrupted active session deterministically
    if (_activeSession != null &&
        _activeSession!.status == SessionStatus.active) {
      final nowUtc = DateTime.now().toUtc();
      if (WellbeingEngine.isSessionExpired(_activeSession!, nowUtc)) {
        await completeActiveSession(recovered: true);
      } else {
        _remainingSeconds = WellbeingEngine.remainingSeconds(
          _activeSession!,
          nowUtc,
        );
        _startTicker();
      }
    }

    _initialized = true;
    notifyListeners();
  }

  void _seedInitialData() {
    _appRestrictions = [
      const AppRestriction(
        id: 'app_ig',
        packageOrToken: 'com.instagram.android',
        displayName: 'Instagram',
        category: 'Social',
        isBlocked: false,
        dailyLimitMinutes: 30,
        blockReelsShorts: true,
      ),
      const AppRestriction(
        id: 'app_yt',
        packageOrToken: 'com.google.android.youtube',
        displayName: 'YouTube',
        category: 'Video',
        isBlocked: false,
        dailyLimitMinutes: 45,
        blockReelsShorts: true,
      ),
      const AppRestriction(
        id: 'app_tt',
        packageOrToken: 'com.zhiliaoapp.musically',
        displayName: 'TikTok',
        category: 'Social',
        isBlocked: true,
        dailyLimitMinutes: 15,
        blockReelsShorts: true,
      ),
      const AppRestriction(
        id: 'app_x',
        packageOrToken: 'com.twitter.android',
        displayName: 'X (Twitter)',
        category: 'News & Social',
        isBlocked: false,
        dailyLimitMinutes: 20,
      ),
    ];

    _websiteRules = [
      const WebsiteRule(
        id: 'web_reddit',
        domainOrKeyword: 'reddit.com',
        ruleType: WebsiteRuleType.denylist,
        category: 'Social',
        activeDuringFocusOnly: true,
      ),
      const WebsiteRule(
        id: 'web_scholar',
        domainOrKeyword: 'scholar.google.com',
        ruleType: WebsiteRuleType.allowlist,
        category: 'Study',
      ),
    ];

    _schedules = [
      const FocusSchedule(
        id: 'sched_morning',
        title: 'Morning Deep Study',
        modeType: BlockingModeType.study,
        startMinuteOfDay: 9 * 60,
        endMinuteOfDay: 12 * 60,
        daysOfWeek: [1, 2, 3, 4, 5],
        locationLabel: 'Library / Desk',
      ),
      const FocusSchedule(
        id: 'sched_night',
        title: 'Night Digital Detox',
        modeType: BlockingModeType.digitalDetox,
        startMinuteOfDay: 22 * 60,
        endMinuteOfDay: 6 * 60,
        daysOfWeek: [1, 2, 3, 4, 5, 6, 7],
      ),
    ];

    _tasks = [
      const PlannerTask(
        id: 'task_1',
        title: 'Review System Architecture & Security Notes',
        priority: TaskPriority.high,
        estimatedMinutes: 50,
        scheduledTimeLabel: '09:00 AM',
      ),
      const PlannerTask(
        id: 'task_2',
        title: 'Complete Practice Problem Set',
        priority: TaskPriority.medium,
        estimatedMinutes: 25,
        scheduledTimeLabel: '11:00 AM',
      ),
    ];

    _usageSummaries = [
      const AppUsageSummary(
        packageOrToken: 'com.instagram.android',
        displayName: 'Instagram',
        category: 'Social',
        usageMinutes: 38,
        launchCount: 14,
        blockedAttempts: 4,
        isVerifiedMeasurement: false,
      ),
      const AppUsageSummary(
        packageOrToken: 'com.google.android.youtube',
        displayName: 'YouTube',
        category: 'Video',
        usageMinutes: 52,
        launchCount: 9,
        blockedAttempts: 2,
        isVerifiedMeasurement: false,
      ),
      const AppUsageSummary(
        packageOrToken: 'com.notion.id',
        displayName: 'Notion',
        category: 'Productivity',
        usageMinutes: 64,
        launchCount: 11,
        blockedAttempts: 0,
        isVerifiedMeasurement: false,
      ),
    ];

    _focusRooms = [
      const FocusRoom(
        id: 'room_1',
        name: 'Deep Work Sprint',
        topic: 'Engineering & Exams',
        inviteCode: 'DEEP-402',
        activeMembers: 14,
        isPublic: true,
        joined: true,
      ),
      const FocusRoom(
        id: 'room_2',
        name: 'Calm Evening Study',
        topic: 'Silent Pomodoro',
        inviteCode: 'CALM-819',
        activeMembers: 8,
        isPublic: true,
      ),
    ];

    _mcpServers = [
      const McpServerConfig(
        id: 'mcp_local',
        name: 'Local MCP Bridge',
        endpointUrl: 'http://127.0.0.1:3333/mcp',
        isEnabled: false,
      ),
    ];

    _externalConnectors = [
      const ExternalConnector(
        id: 'conn_gcal',
        name: 'Google Calendar',
        description: 'Sync study blocks & auto-activate Focus Mode',
      ),
      const ExternalConnector(
        id: 'conn_notion',
        name: 'Notion Tasks',
        description: 'Import study tasks into FOCUS HQ Planner',
      ),
      const ExternalConnector(
        id: 'conn_linear',
        name: 'Linear',
        description: 'Track deep-work sessions against assigned issues',
      ),
      const ExternalConnector(
        id: 'conn_slack',
        name: 'Slack / Discord Status',
        description: 'Auto-set Do Not Disturb during active sessions',
      ),
    ];
  }

  void setThemeMode(ThemeMode mode) {
    _themeMode = mode;
    _persist();
    notifyListeners();
  }

  void setAccountProfile(String displayName, String? email) {
    _displayName = displayName.trim().isEmpty
        ? _displayName
        : displayName.trim();
    _persist();
    notifyListeners();
  }

  void setBlockingMode(BlockingModeType mode) {
    _activeMode = mode;
    _strictModeEnabled = mode == BlockingModeType.strict;
    _bridge.applyBlockingRules(
      mode: mode,
      apps: _appRestrictions,
      websites: _websiteRules,
      strictMode: _strictModeEnabled,
    );
    _persist();
    notifyListeners();
  }

  void setFocusSound(String sound) {
    _focusSound = sound;
    _persist();
    notifyListeners();
  }

  void toggleQuietHours(bool enabled) {
    _quietHoursEnabled = enabled;
    _persist();
    notifyListeners();
  }

  void startFocusSession({
    required FocusTimerType timerType,
    required int durationMinutes,
    required bool strictMode,
    String? notes,
  }) {
    _ticker?.cancel();
    final nowUtc = DateTime.now().toUtc();
    final plannedSeconds = timerType == FocusTimerType.stopwatch
        ? 0
        : durationMinutes * 60;
    _activeSession = FocusSession(
      id: _uuid.v4(),
      timerType: timerType,
      plannedDurationSeconds: plannedSeconds,
      actualDurationSeconds: 0,
      strictMode: strictMode,
      status: SessionStatus.active,
      startedAtUtc: nowUtc,
      targetEndAtUtc: timerType == FocusTimerType.stopwatch
          ? null
          : nowUtc.add(Duration(seconds: plannedSeconds)),
      notes: notes,
    );
    _remainingSeconds = plannedSeconds;
    _strictModeEnabled = strictMode;
    _bridge.applyBlockingRules(
      mode: strictMode ? BlockingModeType.strict : _activeMode,
      apps: _appRestrictions,
      websites: _websiteRules,
      strictMode: strictMode,
    );
    _startTicker();
    _persist();
    notifyListeners();
  }

  void _startTicker() {
    _ticker?.cancel();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (_activeSession == null ||
          _activeSession!.status != SessionStatus.active) {
        return;
      }
      final nowUtc = DateTime.now().toUtc();
      if (WellbeingEngine.isSessionExpired(_activeSession!, nowUtc)) {
        completeActiveSession();
      } else {
        _remainingSeconds = WellbeingEngine.remainingSeconds(
          _activeSession!,
          nowUtc,
        );
        notifyListeners();
      }
    });
  }

  Future<void> completeActiveSession({bool recovered = false}) async {
    if (_activeSession == null) return;
    _ticker?.cancel();
    final nowUtc = DateTime.now().toUtc();
    final actual = _activeSession!.timerType == FocusTimerType.stopwatch
        ? WellbeingEngine.elapsedSeconds(_activeSession!, nowUtc)
        : (_activeSession!.plannedDurationSeconds - _remainingSeconds).clamp(
            60,
            _activeSession!.plannedDurationSeconds,
          );

    final xp = WellbeingEngine.calculateSessionXp(
      completedSeconds: actual,
      strictMode: _activeSession!.strictMode,
      dailyXpAlreadyEarned: _dailyXpEarned,
    );

    final completed = _activeSession!.copyWith(
      actualDurationSeconds: actual,
      status: recovered ? SessionStatus.recovered : SessionStatus.completed,
      endedAtUtc: nowUtc,
      xpAwarded: xp,
    );

    _sessionHistory.insert(0, completed);
    _totalXp += xp;
    _dailyXpEarned += xp;

    final todayIso = DateFormat('yyyy-MM-dd').format(DateTime.now());
    _currentStreak = WellbeingEngine.nextStreak(
      currentStreak: _currentStreak,
      lastQualifiedDateIso: _lastQualifiedDateIso,
      todayDateIso: todayIso,
    );
    _lastQualifiedDateIso = todayIso;
    _activeSession = null;
    _remainingSeconds = 0;

    await _persist();
    notifyListeners();
  }

  Future<void> abortActiveSession({bool emergencyOverride = false}) async {
    if (_activeSession == null) return;
    _ticker?.cancel();
    final nowUtc = DateTime.now().toUtc();
    final aborted = _activeSession!.copyWith(
      actualDurationSeconds: WellbeingEngine.elapsedSeconds(
        _activeSession!,
        nowUtc,
      ),
      status: SessionStatus.aborted,
      endedAtUtc: nowUtc,
    );
    _sessionHistory.insert(0, aborted);
    if (emergencyOverride) {
      _auditLog.insert(
        0,
        '${nowUtc.toIso8601String()} — Emergency override used',
      );
    } else if (_activeSession!.strictMode) {
      _auditLog.insert(
        0,
        '${nowUtc.toIso8601String()} — Strict session exited after delay',
      );
    }
    _activeSession = null;
    _remainingSeconds = 0;
    await _persist();
    notifyListeners();
  }

  void _syncNativeRules() {
    _bridge.applyBlockingRules(
      mode: _activeMode,
      apps: _appRestrictions,
      websites: _websiteRules,
      strictMode: _strictModeEnabled,
    );
  }

  void toggleAppBlock(String id) {
    _appRestrictions = _appRestrictions
        .map((a) => a.id == id ? a.copyWith(isBlocked: !a.isBlocked) : a)
        .toList();
    _syncNativeRules();
    _persist();
    notifyListeners();
  }

  void updateAppDailyLimit(String id, int? minutes) {
    _appRestrictions = _appRestrictions
        .map(
          (a) => a.id == id
              ? AppRestriction(
                  id: a.id,
                  packageOrToken: a.packageOrToken,
                  displayName: a.displayName,
                  category: a.category,
                  isBlocked: a.isBlocked,
                  dailyLimitMinutes: minutes,
                  weeklyLimitMinutes: a.weeklyLimitMinutes,
                  blockReelsShorts: a.blockReelsShorts,
                  weekdayOnly: a.weekdayOnly,
                  weekendOnly: a.weekendOnly,
                )
              : a,
        )
        .toList();
    _syncNativeRules();
    _persist();
    notifyListeners();
  }

  void addMcpServer(String name, String endpointUrl) {
    if (name.trim().isEmpty || endpointUrl.trim().isEmpty) return;
    _mcpServers.add(
      McpServerConfig(
        id: _uuid.v4(),
        name: name.trim(),
        endpointUrl: endpointUrl.trim(),
      ),
    );
    _persist();
    notifyListeners();
  }

  void toggleMcpServer(String id) {
    _mcpServers = _mcpServers
        .map((m) => m.id == id ? m.copyWith(isEnabled: !m.isEnabled) : m)
        .toList();
    _persist();
    notifyListeners();
  }

  Future<void> testMcpServer(String id) async {
    final idx = _mcpServers.indexWhere((m) => m.id == id);
    if (idx == -1) return;
    final res = await _mcpService.testMcpEndpoint(_mcpServers[idx].endpointUrl);
    _mcpServers[idx] = _mcpServers[idx].copyWith(lastStatus: res.message);
    _persist();
    notifyListeners();
  }

  void toggleConnector(String id) {
    _externalConnectors = _externalConnectors
        .map((c) => c.id == id ? c.copyWith(isConnected: !c.isConnected) : c)
        .toList();
    _persist();
    notifyListeners();
  }

  void toggleReelsBlock(String id) {
    _appRestrictions = _appRestrictions
        .map(
          (a) => a.id == id
              ? a.copyWith(blockReelsShorts: !a.blockReelsShorts)
              : a,
        )
        .toList();
    _syncNativeRules();
    _persist();
    notifyListeners();
  }

  void addWebsiteRule(String domain, WebsiteRuleType type) {
    final cleaned = domain.trim().toLowerCase();
    if (cleaned.isEmpty) return;
    _websiteRules.insert(
      0,
      WebsiteRule(
        id: _uuid.v4(),
        domainOrKeyword: cleaned,
        ruleType: type,
        category: 'Custom',
      ),
    );
    _syncNativeRules();
    _persist();
    notifyListeners();
  }

  void toggleWebsiteRule(String id) {
    _websiteRules = _websiteRules
        .map((w) => w.id == id ? w.copyWith(isEnabled: !w.isEnabled) : w)
        .toList();
    _syncNativeRules();
    _persist();
    notifyListeners();
  }

  void toggleSchedule(String id) {
    _schedules = _schedules
        .map((s) => s.id == id ? s.copyWith(isEnabled: !s.isEnabled) : s)
        .toList();
    _persist();
    notifyListeners();
  }

  void addTask(String title, TaskPriority priority, int estimatedMinutes) {
    if (title.trim().isEmpty) return;
    _tasks.insert(
      0,
      PlannerTask(
        id: _uuid.v4(),
        title: title.trim(),
        priority: priority,
        estimatedMinutes: estimatedMinutes,
        scheduledTimeLabel: 'Today',
      ),
    );
    _persist();
    notifyListeners();
  }

  void toggleTaskCompletion(String id) {
    _tasks = _tasks
        .map((t) => t.id == id ? t.copyWith(isCompleted: !t.isCompleted) : t)
        .toList();
    _persist();
    notifyListeners();
  }

  void addMoodEntry({
    required int moodScore,
    required int stressScore,
    required int energyScore,
    String? note,
  }) {
    final todayIso = DateFormat('yyyy-MM-dd').format(DateTime.now());
    _moodEntries.insert(
      0,
      MoodEntry(
        id: _uuid.v4(),
        dateIso: todayIso,
        moodScore: moodScore,
        stressScore: stressScore,
        energyScore: energyScore,
        note: note?.trim().isEmpty == true ? null : note?.trim(),
      ),
    );
    _persist();
    notifyListeners();
  }

  void toggleRoomMembership(String roomId) {
    _focusRooms = _focusRooms.map((r) {
      if (r.id != roomId) return r;
      final joining = !r.joined;
      return r.copyWith(
        joined: joining,
        activeMembers: joining
            ? r.activeMembers + 1
            : (r.activeMembers - 1).clamp(0, 999),
      );
    }).toList();
    _persist();
    notifyListeners();
  }

  void updateConsents(UserConsents updated) {
    _consents = updated;
    _persist();
    notifyListeners();
  }

  Future<void> refreshPermissions() async {
    _permissionHealth = await _bridge.checkPermissionHealth();
    if (_permissionHealth.usageAccessGranted) {
      await refreshRealUsage();
    }
    notifyListeners();
  }

  Future<void> refreshRealUsage() async {
    final real = await _bridge.getRealAppUsage();
    if (real.isNotEmpty) {
      _usageSummaries = real;
      notifyListeners();
    }
  }

  Future<void> syncInstalledApps() async {
    final installed = await _bridge.getInstalledApps();
    if (installed.isEmpty) return;
    final existingByPkg = {
      for (final a in _appRestrictions) a.packageOrToken: a,
    };
    for (final app in installed) {
      existingByPkg.putIfAbsent(app.packageOrToken, () => app);
    }
    _appRestrictions = existingByPkg.values.toList();
    _persist();
    notifyListeners();
  }

  Future<void> openPermissionSettings(String type) =>
      _bridge.openPermissionSettings(type);

  List<AiRecommendation> get aiRecommendations =>
      WellbeingEngine.generateGroundedRecommendations(
        sessions: _sessionHistory,
        usage: _usageSummaries,
        moods: _moodEntries,
        aiEnabled: _consents.aiCoachingEnabled,
      );

  int get todayFocusedMinutes {
    final today = DateTime.now();
    return _sessionHistory
        .where(
          (s) =>
              (s.status == SessionStatus.completed ||
                  s.status == SessionStatus.recovered) &&
              s.startedAtUtc.toLocal().year == today.year &&
              s.startedAtUtc.toLocal().month == today.month &&
              s.startedAtUtc.toLocal().day == today.day,
        )
        .fold<int>(0, (sum, s) => sum + (s.actualDurationSeconds ~/ 60));
  }

  String exportAllDataJson() {
    return const JsonEncoder.withIndent('  ').convert({
      'exported_at_utc': DateTime.now().toUtc().toIso8601String(),
      'profile': {
        'displayName': _displayName,
        'dailyGoalMinutes': _dailyGoalMinutes,
        'totalXp': _totalXp,
        'level': currentLevel,
        'currentStreak': _currentStreak,
      },
      'consents': _consents.toJson(),
      'sessions': _sessionHistory.map((e) => e.toJson()).toList(),
      'appRestrictions': _appRestrictions.map((e) => e.toJson()).toList(),
      'websiteRules': _websiteRules.map((e) => e.toJson()).toList(),
      'schedules': _schedules.map((e) => e.toJson()).toList(),
      'tasks': _tasks.map((e) => e.toJson()).toList(),
      'moodEntries': _moodEntries.map((e) => e.toJson()).toList(),
      'auditLog': _auditLog,
    });
  }

  Future<void> deleteAllLocalData() async {
    _ticker?.cancel();
    _activeSession = null;
    _sessionHistory.clear();
    _tasks.clear();
    _moodEntries.clear();
    _auditLog.clear();
    _totalXp = 0;
    _dailyXpEarned = 0;
    _currentStreak = 0;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_storageKey);
    _seedInitialData();
    notifyListeners();
  }

  Future<void> _persist() async {
    final prefs = await SharedPreferences.getInstance();
    final payload = {
      'themeMode': _themeMode.name,
      'displayName': _displayName,
      'dailyGoalMinutes': _dailyGoalMinutes,
      'activeMode': _activeMode.name,
      'totalXp': _totalXp,
      'dailyXpEarned': _dailyXpEarned,
      'currentStreak': _currentStreak,
      'lastQualifiedDateIso': _lastQualifiedDateIso,
      'focusSound': _focusSound,
      'quietHoursEnabled': _quietHoursEnabled,
      'consents': _consents.toJson(),
      'activeSession': _activeSession?.toJson(),
      'sessions': _sessionHistory.map((e) => e.toJson()).toList(),
      'appRestrictions': _appRestrictions.map((e) => e.toJson()).toList(),
      'websiteRules': _websiteRules.map((e) => e.toJson()).toList(),
      'schedules': _schedules.map((e) => e.toJson()).toList(),
      'tasks': _tasks.map((e) => e.toJson()).toList(),
      'moodEntries': _moodEntries.map((e) => e.toJson()).toList(),
    };
    await prefs.setString(_storageKey, jsonEncode(payload));
  }

  void _restoreFromJson(Map<String, dynamic> data) {
    _seedInitialData();
    _themeMode = ThemeMode.values.byName(
      (data['themeMode'] as String?) ?? ThemeMode.system.name,
    );
    _displayName = (data['displayName'] as String?) ?? 'Focus Explorer';
    _dailyGoalMinutes = (data['dailyGoalMinutes'] as int?) ?? 120;
    _activeMode = BlockingModeType.values.byName(
      (data['activeMode'] as String?) ?? BlockingModeType.normal.name,
    );
    _totalXp = (data['totalXp'] as int?) ?? 120;
    _dailyXpEarned = (data['dailyXpEarned'] as int?) ?? 0;
    _currentStreak = (data['currentStreak'] as int?) ?? 3;
    _lastQualifiedDateIso = data['lastQualifiedDateIso'] as String?;
    _focusSound = (data['focusSound'] as String?) ?? 'Rain (Lo-Fi)';
    _quietHoursEnabled = (data['quietHoursEnabled'] as bool?) ?? true;
    if (data['consents'] is Map<String, dynamic>) {
      _consents = UserConsents.fromJson(
        data['consents'] as Map<String, dynamic>,
      );
    }
    if (data['activeSession'] is Map<String, dynamic>) {
      _activeSession = FocusSession.fromJson(
        data['activeSession'] as Map<String, dynamic>,
      );
    }
    if (data['sessions'] is List) {
      _sessionHistory = (data['sessions'] as List)
          .cast<Map<String, dynamic>>()
          .map(FocusSession.fromJson)
          .toList();
    }
    if (data['appRestrictions'] is List) {
      _appRestrictions = (data['appRestrictions'] as List)
          .cast<Map<String, dynamic>>()
          .map(AppRestriction.fromJson)
          .toList();
    }
    if (data['websiteRules'] is List) {
      _websiteRules = (data['websiteRules'] as List)
          .cast<Map<String, dynamic>>()
          .map(WebsiteRule.fromJson)
          .toList();
    }
    if (data['schedules'] is List) {
      _schedules = (data['schedules'] as List)
          .cast<Map<String, dynamic>>()
          .map(FocusSchedule.fromJson)
          .toList();
    }
    if (data['tasks'] is List) {
      _tasks = (data['tasks'] as List)
          .cast<Map<String, dynamic>>()
          .map(PlannerTask.fromJson)
          .toList();
    }
    if (data['moodEntries'] is List) {
      _moodEntries = (data['moodEntries'] as List)
          .cast<Map<String, dynamic>>()
          .map(MoodEntry.fromJson)
          .toList();
    }
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }
}
