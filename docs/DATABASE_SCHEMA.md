# Database Schema — FOCUS HQ (Supabase PostgreSQL)

All 24 tables live in `public` schema, use `uuid` primary keys (`gen_random_uuid()`), include `created_at` / `updated_at` UTC timestamps, foreign keys with `ON DELETE CASCADE`, and strict Row Level Security (RLS).

## Table Inventory
1. `profiles` — User display name, avatar, timezone, daily focus goal (minutes), onboarding status.
2. `user_preferences` — Theme mode, sound/haptics, Pomodoro defaults, strict-mode preferences.
3. `user_devices` — Registered devices (`android`, `ios`, `web`), OS version, last sync timestamp, permission health snapshot.
4. `focus_profiles` — 7 built-in + custom blocking modes (`light`, `normal`, `strict`, `deep_work`, `study`, `digital_detox`, `custom`).
5. `focus_sessions` — Active/completed/interrupted focus sessions (`mode`, `started_at`, `target_end_at`, `ended_at`, `strict_mode`, `status`, `xp_awarded`).
6. `focus_schedules` — Recurring weekday/weekend automation rules (time window, location trigger, profile ID).
7. `app_restrictions` — Per-app or per-category block rules, daily/weekly limits (minutes), Reels/Shorts feed flags.
8. `app_usage_summaries` — Daily aggregated usage minutes, launch counts, and blocked attempts per app/category.
9. `website_rules` — Domain allowlist/denylist, category filters (e.g., adult, social, news), schedule binding.
10. `notification_preferences` — Quiet hours, excluded apps, priority rules, summary cadence.
11. `notification_summaries` — On-device or consented daily/session notification counts by priority (no raw PII stored).
12. `daily_goals` — Daily focus minutes target, max screen-time target, completion status.
13. `tasks` — Planner tasks with priority, deadline, estimated focus sessions, recurrence, and completion state.
14. `habits` — Daily/weekly wellbeing & focus habits with target frequency.
15. `mood_entries` — Daily mood score (1-5), stress (1-5), energy (1-5), and encrypted/private journal note.
16. `achievements` — Catalog of unlocked achievement badges per user.
17. `user_xp` — Total XP, current level, daily XP cap tracking (server-validated).
18. `focus_streaks` — Current streak, longest streak, last qualified date, freeze tokens.
19. `focus_rooms` — Public/private multiplayer study rooms with invite code and active session settings.
20. `focus_room_members` — Membership join table (`room_id`, `user_id`, `role`, `status`, `joined_at`).
21. `accountability_partners` — Paired user relationships with approval permissions for Strict Mode exits.
22. `ai_recommendations` — Opt-in AI insights, distraction risk alerts, and actionable schedule suggestions.
23. `user_consents` — Explicit consent flags (`ai_coaching`, `cloud_sync`, `multiplayer_profile`, `telemetry`) with timestamps.
24. `audit_events` — Security & tamper-detection audit log (`permission_revoked`, `time_jump_detected`, `emergency_override`, `data_export`).
