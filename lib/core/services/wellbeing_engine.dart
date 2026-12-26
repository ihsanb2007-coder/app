import '../models/wellbeing_models.dart';

class WellbeingEngine {
  static const int dailyHealthyXpCap = 600;
  static const int maxSingleSessionXp = 300;

  /// Computes remaining seconds for a countdown/pomodoro session deterministically
  /// from UTC timestamps so background kills and restarts recover accurately.
  static int remainingSeconds(FocusSession session, DateTime nowUtc) {
    if (session.timerType == FocusTimerType.stopwatch) {
      return elapsedSeconds(session, nowUtc);
    }
    if (session.targetEndAtUtc == null) return session.plannedDurationSeconds;
    final diff = session.targetEndAtUtc!.difference(nowUtc).inSeconds;
    return diff < 0 ? 0 : diff;
  }

  static int elapsedSeconds(FocusSession session, DateTime nowUtc) {
    final diff = nowUtc.difference(session.startedAtUtc).inSeconds;
    return diff < 0 ? 0 : diff;
  }

  static bool isSessionExpired(FocusSession session, DateTime nowUtc) {
    if (session.timerType == FocusTimerType.stopwatch) return false;
    if (session.targetEndAtUtc == null) return false;
    return !nowUtc.isBefore(session.targetEndAtUtc!);
  }

  /// Detects suspicious wall-clock jumps compared to monotonic elapsed time.
  static bool detectClockTamper({
    required DateTime previousWallUtc,
    required DateTime currentWallUtc,
    required Duration monotonicDelta,
    Duration tolerance = const Duration(seconds: 90),
  }) {
    final wallDelta = currentWallUtc.difference(previousWallUtc);
    final drift = (wallDelta - monotonicDelta).abs();
    return drift > tolerance;
  }

  /// Evaluates if a daily or weekly app quota is exceeded.
  static bool isQuotaExceeded({
    required AppRestriction rule,
    required int usedTodayMinutes,
    required int usedThisWeekMinutes,
  }) {
    if (rule.isBlocked) return true;
    if (rule.dailyLimitMinutes != null &&
        usedTodayMinutes >= rule.dailyLimitMinutes!) {
      return true;
    }
    if (rule.weeklyLimitMinutes != null &&
        usedThisWeekMinutes >= rule.weeklyLimitMinutes!) {
      return true;
    }
    return false;
  }

  static int? remainingDailyMinutes(AppRestriction rule, int usedTodayMinutes) {
    if (rule.dailyLimitMinutes == null) return null;
    final rem = rule.dailyLimitMinutes! - usedTodayMinutes;
    return rem < 0 ? 0 : rem;
  }

  /// Checks whether a recurring schedule is active at [localTime], supporting
  /// overnight windows (e.g., 22:00 to 06:00).
  static bool isScheduleActiveAt(FocusSchedule schedule, DateTime localTime) {
    if (!schedule.isEnabled) return false;
    final minuteOfDay = localTime.hour * 60 + localTime.minute;
    final weekday = localTime.weekday; // 1 = Mon .. 7 = Sun

    if (schedule.startMinuteOfDay <= schedule.endMinuteOfDay) {
      return schedule.daysOfWeek.contains(weekday) &&
          minuteOfDay >= schedule.startMinuteOfDay &&
          minuteOfDay < schedule.endMinuteOfDay;
    } else {
      // Overnight schedule: either after start on weekday, or before end from previous day
      final prevDay = weekday == 1 ? 7 : weekday - 1;
      final afterStart =
          schedule.daysOfWeek.contains(weekday) &&
          minuteOfDay >= schedule.startMinuteOfDay;
      final beforeEnd =
          schedule.daysOfWeek.contains(prevDay) &&
          minuteOfDay < schedule.endMinuteOfDay;
      return afterStart || beforeEnd;
    }
  }

  /// Calculates healthy XP without rewarding excessive overwork.
  static int calculateSessionXp({
    required int completedSeconds,
    required bool strictMode,
    required int dailyXpAlreadyEarned,
  }) {
    if (completedSeconds < 60) return 0;
    final minutes = completedSeconds ~/ 60;
    final baseXp = minutes * 2;
    final bonus = strictMode ? (baseXp * 0.2).floor() : 0;
    final sessionXp = (baseXp + bonus).clamp(0, maxSingleSessionXp);
    final remainingCap = (dailyHealthyXpCap - dailyXpAlreadyEarned).clamp(
      0,
      dailyHealthyXpCap,
    );
    return sessionXp > remainingCap ? remainingCap : sessionXp;
  }

  static int levelFromXp(int totalXp) => (totalXp ~/ 500) + 1;

  /// Updates streak count given last qualified date (YYYY-MM-DD) and today's date.
  static int nextStreak({
    required int currentStreak,
    required String? lastQualifiedDateIso,
    required String todayDateIso,
  }) {
    if (lastQualifiedDateIso == null) return 1;
    if (lastQualifiedDateIso == todayDateIso) return currentStreak;
    final last = DateTime.parse(lastQualifiedDateIso);
    final today = DateTime.parse(todayDateIso);
    final diffDays = today.difference(last).inDays;
    if (diffDays == 1) return currentStreak + 1;
    return 1;
  }

  /// Generates grounded AI Coach recommendations strictly from real local data.
  static List<AiRecommendation> generateGroundedRecommendations({
    required List<FocusSession> sessions,
    required List<AppUsageSummary> usage,
    required List<MoodEntry> moods,
    required bool aiEnabled,
  }) {
    if (!aiEnabled) {
      return const [
        AiRecommendation(
          id: 'ai_disabled',
          category: 'privacy',
          title: 'AI Focus Coach is paused',
          summary: 'Enable AI Coaching in Privacy Centre to analyze your focus sessions and distraction patterns.',
        ),
      ];
    }

    final recs = <AiRecommendation>[];
    final aborted = sessions
        .where((s) => s.status == SessionStatus.aborted)
        .length;
    final completed = sessions
        .where((s) => s.status == SessionStatus.completed)
        .toList();

    if (aborted >= 2) {
      recs.add(
        const AiRecommendation(
          id: 'focus_risk_short',
          category: 'focus_risk',
          title: 'Adjust session length to reduce early exits',
          summary: 'You interrupted multiple recent sessions early. Try a 25-minute Pomodoro with a 5-minute breathing break.',
          suggestedMinutes: 25,
        ),
      );
    } else if (completed.isNotEmpty) {
      final avgMin =
          (completed.fold<int>(0, (a, s) => a + s.actualDurationSeconds) /
                  completed.length /
                  60)
              .round();
      recs.add(
        AiRecommendation(
          id: 'consistency_positive',
          category: 'weekly_report',
          title: 'Steady focus rhythm ($avgMin min avg)',
          summary:
              'You completed ${completed.length} focus sessions cleanly. Keep breaks consistent to avoid fatigue.',
          suggestedMinutes: avgMin.clamp(20, 60),
        ),
      );
    }

    if (usage.isNotEmpty) {
      final sorted = [...usage]
        ..sort((a, b) => b.usageMinutes.compareTo(a.usageMinutes));
      final top = sorted.first;
      recs.add(
        AiRecommendation(
          id: 'distraction_trigger_top',
          category: 'distraction_prediction',
          title: 'High usage on ${top.displayName} (${top.usageMinutes}m)',
          summary:
              '${top.displayName} accounts for your highest tracked screen time. Activating Digital Detox or a daily quota can protect your peak study hours.',
        ),
      );
    }

    if (moods.isNotEmpty) {
      final latestMood = moods.first;
      if (latestMood.stressScore >= 4) {
        recs.add(
          const AiRecommendation(
            id: 'wellbeing_break',
            category: 'break',
            title: 'High stress noted in check-in',
            summary: 'Your recent check-in shows elevated stress. Consider a 3-minute guided breathing reset before your next block.',
          ),
        );
      }
    }

    if (recs.isEmpty) {
      recs.add(
        const AiRecommendation(
          id: 'getting_started',
          category: 'schedule',
          title: 'Start your first 25-minute Focus block',
          summary: 'Complete a session or log a mood check-in to unlock personalized, data-grounded insights.',
          suggestedMinutes: 25,
        ),
      );
    }

    return recs;
  }
}
