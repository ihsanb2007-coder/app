-- FOCUS HQ Initial Normalized Schema (24 Tables)
-- Compatible with Supabase PostgreSQL 15+

CREATE EXTENSION IF NOT EXISTS "pgcrypto";

-- Helper trigger function to keep updated_at current
CREATE OR REPLACE FUNCTION public.set_updated_at()
RETURNS TRIGGER AS $$
BEGIN
  NEW.updated_at = NOW();
  RETURN NEW;
END;
$$ LANGUAGE plpgsql;

-- 1. profiles
CREATE TABLE public.profiles (
  id UUID PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
  display_name TEXT NOT NULL DEFAULT 'Focus Explorer',
  avatar_url TEXT,
  timezone TEXT NOT NULL DEFAULT 'UTC',
  daily_focus_goal_minutes INTEGER NOT NULL DEFAULT 120 CHECK (daily_focus_goal_minutes BETWEEN 15 AND 720),
  onboarding_completed BOOLEAN NOT NULL DEFAULT FALSE,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- 2. user_preferences
CREATE TABLE public.user_preferences (
  user_id UUID PRIMARY KEY REFERENCES public.profiles(id) ON DELETE CASCADE,
  theme_mode TEXT NOT NULL DEFAULT 'system' CHECK (theme_mode IN ('light', 'dark', 'system')),
  sound_enabled BOOLEAN NOT NULL DEFAULT TRUE,
  haptics_enabled BOOLEAN NOT NULL DEFAULT TRUE,
  pomodoro_focus_minutes INTEGER NOT NULL DEFAULT 25 CHECK (pomodoro_focus_minutes BETWEEN 5 AND 180),
  pomodoro_short_break_minutes INTEGER NOT NULL DEFAULT 5 CHECK (pomodoro_short_break_minutes BETWEEN 1 AND 30),
  pomodoro_long_break_minutes INTEGER NOT NULL DEFAULT 15 CHECK (pomodoro_long_break_minutes BETWEEN 5 AND 60),
  pomodoro_rounds INTEGER NOT NULL DEFAULT 4 CHECK (pomodoro_rounds BETWEEN 1 AND 12),
  auto_start_breaks BOOLEAN NOT NULL DEFAULT FALSE,
  biometric_lock_enabled BOOLEAN NOT NULL DEFAULT FALSE,
  strict_exit_delay_seconds INTEGER NOT NULL DEFAULT 30 CHECK (strict_exit_delay_seconds BETWEEN 10 AND 300),
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- 3. user_devices
CREATE TABLE public.user_devices (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  device_name TEXT NOT NULL,
  platform TEXT NOT NULL CHECK (platform IN ('android', 'ios', 'web')),
  os_version TEXT,
  app_version TEXT,
  permission_health JSONB NOT NULL DEFAULT '{}'::JSONB,
  last_synced_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- 4. focus_profiles
CREATE TABLE public.focus_profiles (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  name TEXT NOT NULL,
  mode_type TEXT NOT NULL CHECK (mode_type IN ('light', 'normal', 'strict', 'deep_work', 'study', 'digital_detox', 'custom')),
  block_reels_shorts BOOLEAN NOT NULL DEFAULT TRUE,
  strict_mode_default BOOLEAN NOT NULL DEFAULT FALSE,
  is_active BOOLEAN NOT NULL DEFAULT FALSE,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- 5. focus_sessions
CREATE TABLE public.focus_sessions (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  profile_id UUID REFERENCES public.focus_profiles(id) ON DELETE SET NULL,
  device_id UUID REFERENCES public.user_devices(id) ON DELETE SET NULL,
  timer_type TEXT NOT NULL CHECK (timer_type IN ('pomodoro', 'deep_work', 'study', 'custom_countdown', 'stopwatch')),
  planned_duration_seconds INTEGER NOT NULL CHECK (planned_duration_seconds >= 0),
  actual_duration_seconds INTEGER NOT NULL DEFAULT 0 CHECK (actual_duration_seconds >= 0),
  strict_mode BOOLEAN NOT NULL DEFAULT FALSE,
  status TEXT NOT NULL DEFAULT 'active' CHECK (status IN ('active', 'paused', 'completed', 'aborted', 'recovered')),
  notes TEXT,
  xp_awarded INTEGER NOT NULL DEFAULT 0 CHECK (xp_awarded >= 0 AND xp_awarded <= 500),
  started_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  target_end_at TIMESTAMPTZ,
  ended_at TIMESTAMPTZ,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- 6. focus_schedules
CREATE TABLE public.focus_schedules (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  profile_id UUID REFERENCES public.focus_profiles(id) ON DELETE CASCADE,
  title TEXT NOT NULL,
  start_minute_of_day INTEGER NOT NULL CHECK (start_minute_of_day BETWEEN 0 AND 1439),
  end_minute_of_day INTEGER NOT NULL CHECK (end_minute_of_day BETWEEN 0 AND 1439),
  days_of_week SMALLINT[] NOT NULL DEFAULT '{1,2,3,4,5}',
  location_label TEXT,
  is_enabled BOOLEAN NOT NULL DEFAULT TRUE,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- 7. app_restrictions
CREATE TABLE public.app_restrictions (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  profile_id UUID REFERENCES public.focus_profiles(id) ON DELETE CASCADE,
  package_or_token TEXT NOT NULL,
  display_name TEXT NOT NULL,
  category TEXT NOT NULL DEFAULT 'social',
  is_blocked BOOLEAN NOT NULL DEFAULT TRUE,
  daily_limit_minutes INTEGER CHECK (daily_limit_minutes IS NULL OR daily_limit_minutes > 0),
  weekly_limit_minutes INTEGER CHECK (weekly_limit_minutes IS NULL OR weekly_limit_minutes > 0),
  block_reels_shorts BOOLEAN NOT NULL DEFAULT FALSE,
  weekday_only BOOLEAN NOT NULL DEFAULT FALSE,
  weekend_only BOOLEAN NOT NULL DEFAULT FALSE,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- 8. app_usage_summaries
CREATE TABLE public.app_usage_summaries (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  device_id UUID REFERENCES public.user_devices(id) ON DELETE SET NULL,
  usage_date DATE NOT NULL,
  package_or_token TEXT NOT NULL,
  display_name TEXT NOT NULL,
  category TEXT NOT NULL DEFAULT 'other',
  usage_seconds INTEGER NOT NULL DEFAULT 0 CHECK (usage_seconds >= 0),
  launch_count INTEGER NOT NULL DEFAULT 0 CHECK (launch_count >= 0),
  blocked_attempts INTEGER NOT NULL DEFAULT 0 CHECK (blocked_attempts >= 0),
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  UNIQUE (user_id, device_id, usage_date, package_or_token)
);

-- 9. website_rules
CREATE TABLE public.website_rules (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  domain_or_keyword TEXT NOT NULL,
  rule_type TEXT NOT NULL CHECK (rule_type IN ('denylist', 'allowlist', 'category')),
  category TEXT NOT NULL DEFAULT 'custom',
  active_during_focus_only BOOLEAN NOT NULL DEFAULT FALSE,
  is_enabled BOOLEAN NOT NULL DEFAULT TRUE,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- 10. notification_preferences
CREATE TABLE public.notification_preferences (
  user_id UUID PRIMARY KEY REFERENCES public.profiles(id) ON DELETE CASCADE,
  triage_enabled BOOLEAN NOT NULL DEFAULT FALSE,
  quiet_start_minute INTEGER CHECK (quiet_start_minute IS NULL OR quiet_start_minute BETWEEN 0 AND 1439),
  quiet_end_minute INTEGER CHECK (quiet_end_minute IS NULL OR quiet_end_minute BETWEEN 0 AND 1439),
  excluded_packages TEXT[] NOT NULL DEFAULT '{}',
  preserve_emergency_calls BOOLEAN NOT NULL DEFAULT TRUE,
  summary_cadence TEXT NOT NULL DEFAULT 'session_end' CHECK (summary_cadence IN ('off', 'session_end', 'hourly', 'daily')),
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- 11. notification_summaries
CREATE TABLE public.notification_summaries (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  summary_date DATE NOT NULL,
  high_priority_count INTEGER NOT NULL DEFAULT 0 CHECK (high_priority_count >= 0),
  normal_priority_count INTEGER NOT NULL DEFAULT 0 CHECK (normal_priority_count >= 0),
  silenced_count INTEGER NOT NULL DEFAULT 0 CHECK (silenced_count >= 0),
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  UNIQUE (user_id, summary_date)
);

-- 12. daily_goals
CREATE TABLE public.daily_goals (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  goal_date DATE NOT NULL,
  target_focus_minutes INTEGER NOT NULL DEFAULT 120 CHECK (target_focus_minutes > 0),
  completed_focus_minutes INTEGER NOT NULL DEFAULT 0 CHECK (completed_focus_minutes >= 0),
  max_distraction_minutes INTEGER NOT NULL DEFAULT 60 CHECK (max_distraction_minutes >= 0),
  is_met BOOLEAN NOT NULL DEFAULT FALSE,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  UNIQUE (user_id, goal_date)
);

-- 13. tasks
CREATE TABLE public.tasks (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  title TEXT NOT NULL,
  description TEXT,
  priority TEXT NOT NULL DEFAULT 'medium' CHECK (priority IN ('low', 'medium', 'high', 'urgent')),
  scheduled_start TIMESTAMPTZ,
  due_at TIMESTAMPTZ,
  estimated_minutes INTEGER NOT NULL DEFAULT 25 CHECK (estimated_minutes BETWEEN 5 AND 480),
  recurrence TEXT NOT NULL DEFAULT 'none' CHECK (recurrence IN ('none', 'daily', 'weekdays', 'weekly')),
  is_completed BOOLEAN NOT NULL DEFAULT FALSE,
  completed_at TIMESTAMPTZ,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- 14. habits
CREATE TABLE public.habits (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  title TEXT NOT NULL,
  target_days_per_week INTEGER NOT NULL DEFAULT 5 CHECK (target_days_per_week BETWEEN 1 AND 7),
  current_streak INTEGER NOT NULL DEFAULT 0 CHECK (current_streak >= 0),
  last_completed_date DATE,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- 15. mood_entries
CREATE TABLE public.mood_entries (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  entry_date DATE NOT NULL DEFAULT CURRENT_DATE,
  mood_score SMALLINT NOT NULL CHECK (mood_score BETWEEN 1 AND 5),
  stress_score SMALLINT NOT NULL CHECK (stress_score BETWEEN 1 AND 5),
  energy_score SMALLINT NOT NULL CHECK (energy_score BETWEEN 1 AND 5),
  encrypted_note TEXT,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- 16. achievements
CREATE TABLE public.achievements (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  badge_code TEXT NOT NULL,
  title TEXT NOT NULL,
  description TEXT NOT NULL,
  unlocked_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  UNIQUE (user_id, badge_code)
);

-- 17. user_xp
CREATE TABLE public.user_xp (
  user_id UUID PRIMARY KEY REFERENCES public.profiles(id) ON DELETE CASCADE,
  total_xp INTEGER NOT NULL DEFAULT 0 CHECK (total_xp >= 0),
  current_level INTEGER NOT NULL DEFAULT 1 CHECK (current_level >= 1),
  daily_xp_earned INTEGER NOT NULL DEFAULT 0 CHECK (daily_xp_earned >= 0),
  daily_xp_reset_date DATE NOT NULL DEFAULT CURRENT_DATE,
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- 18. focus_streaks
CREATE TABLE public.focus_streaks (
  user_id UUID PRIMARY KEY REFERENCES public.profiles(id) ON DELETE CASCADE,
  current_streak INTEGER NOT NULL DEFAULT 0 CHECK (current_streak >= 0),
  longest_streak INTEGER NOT NULL DEFAULT 0 CHECK (longest_streak >= 0),
  last_qualified_date DATE,
  freeze_tokens INTEGER NOT NULL DEFAULT 1 CHECK (freeze_tokens >= 0 AND freeze_tokens <= 3),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- 19. focus_rooms
CREATE TABLE public.focus_rooms (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  owner_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  name TEXT NOT NULL,
  topic TEXT NOT NULL DEFAULT 'Deep Study',
  is_public BOOLEAN NOT NULL DEFAULT FALSE,
  invite_code TEXT NOT NULL UNIQUE,
  max_members INTEGER NOT NULL DEFAULT 25 CHECK (max_members BETWEEN 2 AND 100),
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- 20. focus_room_members
CREATE TABLE public.focus_room_members (
  room_id UUID NOT NULL REFERENCES public.focus_rooms(id) ON DELETE CASCADE,
  user_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  role TEXT NOT NULL DEFAULT 'member' CHECK (role IN ('owner', 'moderator', 'member')),
  focus_status TEXT NOT NULL DEFAULT 'idle' CHECK (focus_status IN ('idle', 'focusing', 'on_break')),
  weekly_focus_minutes INTEGER NOT NULL DEFAULT 0 CHECK (weekly_focus_minutes >= 0),
  joined_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  PRIMARY KEY (room_id, user_id)
);

-- 21. accountability_partners
CREATE TABLE public.accountability_partners (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  partner_user_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  status TEXT NOT NULL DEFAULT 'pending' CHECK (status IN ('pending', 'accepted', 'declined')),
  can_approve_strict_exit BOOLEAN NOT NULL DEFAULT FALSE,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  UNIQUE (user_id, partner_user_id),
  CHECK (user_id <> partner_user_id)
);

-- 22. ai_recommendations
CREATE TABLE public.ai_recommendations (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  category TEXT NOT NULL CHECK (category IN ('distraction_prediction', 'focus_risk', 'schedule', 'break', 'weekly_report')),
  title TEXT NOT NULL,
  summary TEXT NOT NULL,
  action_payload JSONB NOT NULL DEFAULT '{}'::JSONB,
  is_dismissed BOOLEAN NOT NULL DEFAULT FALSE,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- 23. user_consents
CREATE TABLE public.user_consents (
  user_id UUID PRIMARY KEY REFERENCES public.profiles(id) ON DELETE CASCADE,
  ai_coaching_enabled BOOLEAN NOT NULL DEFAULT FALSE,
  cloud_sync_enabled BOOLEAN NOT NULL DEFAULT TRUE,
  multiplayer_visible BOOLEAN NOT NULL DEFAULT FALSE,
  analytics_telemetry_enabled BOOLEAN NOT NULL DEFAULT FALSE,
  consented_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- 24. audit_events
CREATE TABLE public.audit_events (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  device_id UUID REFERENCES public.user_devices(id) ON DELETE SET NULL,
  event_type TEXT NOT NULL CHECK (event_type IN (
    'permission_revoked', 'time_jump_detected', 'timezone_changed',
    'emergency_override', 'strict_session_aborted', 'data_exported', 'account_deleted'
  )),
  metadata JSONB NOT NULL DEFAULT '{}'::JSONB,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- Performance Indexes
CREATE INDEX idx_focus_sessions_user_started ON public.focus_sessions (user_id, started_at DESC);
CREATE INDEX idx_app_usage_user_date ON public.app_usage_summaries (user_id, usage_date DESC);
CREATE INDEX idx_tasks_user_due ON public.tasks (user_id, is_completed, due_at);
CREATE INDEX idx_mood_user_date ON public.mood_entries (user_id, entry_date DESC);
CREATE INDEX idx_audit_events_user_created ON public.audit_events (user_id, created_at DESC);
CREATE INDEX idx_room_members_user ON public.focus_room_members (user_id);

-- Updated_at Triggers
CREATE TRIGGER trg_profiles_updated BEFORE UPDATE ON public.profiles FOR EACH ROW EXECUTE FUNCTION public.set_updated_at();
CREATE TRIGGER trg_prefs_updated BEFORE UPDATE ON public.user_preferences FOR EACH ROW EXECUTE FUNCTION public.set_updated_at();
CREATE TRIGGER trg_devices_updated BEFORE UPDATE ON public.user_devices FOR EACH ROW EXECUTE FUNCTION public.set_updated_at();
CREATE TRIGGER trg_focus_profiles_updated BEFORE UPDATE ON public.focus_profiles FOR EACH ROW EXECUTE FUNCTION public.set_updated_at();
CREATE TRIGGER trg_focus_sessions_updated BEFORE UPDATE ON public.focus_sessions FOR EACH ROW EXECUTE FUNCTION public.set_updated_at();
CREATE TRIGGER trg_focus_schedules_updated BEFORE UPDATE ON public.focus_schedules FOR EACH ROW EXECUTE FUNCTION public.set_updated_at();
CREATE TRIGGER trg_app_restrictions_updated BEFORE UPDATE ON public.app_restrictions FOR EACH ROW EXECUTE FUNCTION public.set_updated_at();
CREATE TRIGGER trg_website_rules_updated BEFORE UPDATE ON public.website_rules FOR EACH ROW EXECUTE FUNCTION public.set_updated_at();
CREATE TRIGGER trg_notif_prefs_updated BEFORE UPDATE ON public.notification_preferences FOR EACH ROW EXECUTE FUNCTION public.set_updated_at();
CREATE TRIGGER trg_daily_goals_updated BEFORE UPDATE ON public.daily_goals FOR EACH ROW EXECUTE FUNCTION public.set_updated_at();
CREATE TRIGGER trg_tasks_updated BEFORE UPDATE ON public.tasks FOR EACH ROW EXECUTE FUNCTION public.set_updated_at();
CREATE TRIGGER trg_habits_updated BEFORE UPDATE ON public.habits FOR EACH ROW EXECUTE FUNCTION public.set_updated_at();
CREATE TRIGGER trg_mood_updated BEFORE UPDATE ON public.mood_entries FOR EACH ROW EXECUTE FUNCTION public.set_updated_at();
CREATE TRIGGER trg_rooms_updated BEFORE UPDATE ON public.focus_rooms FOR EACH ROW EXECUTE FUNCTION public.set_updated_at();
CREATE TRIGGER trg_consents_updated BEFORE UPDATE ON public.user_consents FOR EACH ROW EXECUTE FUNCTION public.set_updated_at();
