import 'package:flutter_test/flutter_test.dart';
import 'package:focus_hq/core/models/wellbeing_models.dart';
import 'package:focus_hq/core/services/wellbeing_engine.dart';

void main() {
  group('WellbeingEngine Timer & Recovery', () {
    test('computes deterministic remaining seconds and expiration', () {
      final start = DateTime.utc(2026, 12, 26, 10, 0, 0);
      final session = FocusSession(
        id: 's1',
        timerType: FocusTimerType.pomodoro,
        plannedDurationSeconds: 1500,
        actualDurationSeconds: 0,
        strictMode: true,
        status: SessionStatus.active,
        startedAtUtc: start,
        targetEndAtUtc: start.add(const Duration(minutes: 25)),
      );

      expect(
        WellbeingEngine.remainingSeconds(
          session,
          start.add(const Duration(minutes: 10)),
        ),
        900,
      );
      expect(
        WellbeingEngine.isSessionExpired(
          session,
          start.add(const Duration(minutes: 24)),
        ),
        isFalse,
      );
      expect(
        WellbeingEngine.isSessionExpired(
          session,
          start.add(const Duration(minutes: 25)),
        ),
        isTrue,
      );
    });

    test('detects suspicious wall-clock tamper jumps', () {
      final t0 = DateTime.utc(2026, 12, 26, 10, 0, 0);
      final t1 = t0.add(const Duration(minutes: 30)); // jumped 30m
      expect(
        WellbeingEngine.detectClockTamper(
          previousWallUtc: t0,
          currentWallUtc: t1,
          monotonicDelta: const Duration(minutes: 1),
        ),
        isTrue,
      );
    });
  });

  group('WellbeingEngine Quotas & Schedules', () {
    test('evaluates daily and weekly app limits accurately', () {
      const rule = AppRestriction(
        id: 'ig',
        packageOrToken: 'com.instagram.android',
        displayName: 'Instagram',
        category: 'Social',
        isBlocked: false,
        dailyLimitMinutes: 30,
        weeklyLimitMinutes: 150,
      );

      expect(
        WellbeingEngine.isQuotaExceeded(
          rule: rule,
          usedTodayMinutes: 20,
          usedThisWeekMinutes: 100,
        ),
        isFalse,
      );
      expect(WellbeingEngine.remainingDailyMinutes(rule, 20), 10);
      expect(
        WellbeingEngine.isQuotaExceeded(
          rule: rule,
          usedTodayMinutes: 30,
          usedThisWeekMinutes: 100,
        ),
        isTrue,
      );
      expect(
        WellbeingEngine.isQuotaExceeded(
          rule: rule,
          usedTodayMinutes: 10,
          usedThisWeekMinutes: 150,
        ),
        isTrue,
      );
    });

    test('evaluates overnight schedules across midnight', () {
      const nightSchedule = FocusSchedule(
        id: 'night',
        title: 'Night Detox',
        modeType: BlockingModeType.digitalDetox,
        startMinuteOfDay: 22 * 60, // 22:00
        endMinuteOfDay: 6 * 60, // 06:00
        daysOfWeek: [1, 2, 3, 4, 5, 6, 7],
      );

      expect(
        WellbeingEngine.isScheduleActiveAt(
          nightSchedule,
          DateTime(2026, 12, 26, 23, 30),
        ),
        isTrue,
      );
      expect(
        WellbeingEngine.isScheduleActiveAt(
          nightSchedule,
          DateTime(2026, 12, 27, 5, 15),
        ),
        isTrue,
      );
      expect(
        WellbeingEngine.isScheduleActiveAt(
          nightSchedule,
          DateTime(2026, 12, 27, 14, 0),
        ),
        isFalse,
      );
    });
  });

  group('WellbeingEngine Healthy XP, Streaks & AI Coach', () {
    test('caps single-session and daily XP to prevent overwork rewards', () {
      final xp = WellbeingEngine.calculateSessionXp(
        completedSeconds: 36000, // 10 hours
        strictMode: true,
        dailyXpAlreadyEarned: 500,
      );
      expect(xp, 100); // 600 daily cap - 500 already earned
    });

    test('increments streak on consecutive day and resets after gap', () {
      expect(
        WellbeingEngine.nextStreak(
          currentStreak: 4,
          lastQualifiedDateIso: '2026-12-25',
          todayDateIso: '2026-12-26',
        ),
        5,
      );
      expect(
        WellbeingEngine.nextStreak(
          currentStreak: 4,
          lastQualifiedDateIso: '2026-12-20',
          todayDateIso: '2026-12-26',
        ),
        1,
      );
    });

    test('respects AI consent toggle in recommendations', () {
      final disabled = WellbeingEngine.generateGroundedRecommendations(
        sessions: const [],
        usage: const [],
        moods: const [],
        aiEnabled: false,
      );
      expect(disabled.first.id, 'ai_disabled');
    });
  });
}
