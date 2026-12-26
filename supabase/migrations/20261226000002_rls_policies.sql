-- FOCUS HQ Row Level Security (RLS) Policies
-- Ensures strict per-user isolation and explicit group membership checks.

ALTER TABLE public.profiles ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.user_preferences ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.user_devices ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.focus_profiles ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.focus_sessions ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.focus_schedules ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.app_restrictions ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.app_usage_summaries ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.website_rules ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.notification_preferences ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.notification_summaries ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.daily_goals ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.tasks ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.habits ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.mood_entries ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.achievements ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.user_xp ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.focus_streaks ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.focus_rooms ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.focus_room_members ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.accountability_partners ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.ai_recommendations ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.user_consents ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.audit_events ENABLE ROW LEVEL SECURITY;

-- Profiles (own row)
CREATE POLICY "profiles_own_select" ON public.profiles FOR SELECT USING (auth.uid() = id);
CREATE POLICY "profiles_own_insert" ON public.profiles FOR INSERT WITH CHECK (auth.uid() = id);
CREATE POLICY "profiles_own_update" ON public.profiles FOR UPDATE USING (auth.uid() = id);
CREATE POLICY "profiles_own_delete" ON public.profiles FOR DELETE USING (auth.uid() = id);

-- Standard user_id ownership policies
CREATE POLICY "user_preferences_own" ON public.user_preferences FOR ALL USING (auth.uid() = user_id) WITH CHECK (auth.uid() = user_id);
CREATE POLICY "user_devices_own" ON public.user_devices FOR ALL USING (auth.uid() = user_id) WITH CHECK (auth.uid() = user_id);
CREATE POLICY "focus_profiles_own" ON public.focus_profiles FOR ALL USING (auth.uid() = user_id) WITH CHECK (auth.uid() = user_id);
CREATE POLICY "focus_sessions_own" ON public.focus_sessions FOR ALL USING (auth.uid() = user_id) WITH CHECK (auth.uid() = user_id);
CREATE POLICY "focus_schedules_own" ON public.focus_schedules FOR ALL USING (auth.uid() = user_id) WITH CHECK (auth.uid() = user_id);
CREATE POLICY "app_restrictions_own" ON public.app_restrictions FOR ALL USING (auth.uid() = user_id) WITH CHECK (auth.uid() = user_id);
CREATE POLICY "app_usage_summaries_own" ON public.app_usage_summaries FOR ALL USING (auth.uid() = user_id) WITH CHECK (auth.uid() = user_id);
CREATE POLICY "website_rules_own" ON public.website_rules FOR ALL USING (auth.uid() = user_id) WITH CHECK (auth.uid() = user_id);
CREATE POLICY "notification_preferences_own" ON public.notification_preferences FOR ALL USING (auth.uid() = user_id) WITH CHECK (auth.uid() = user_id);
CREATE POLICY "notification_summaries_own" ON public.notification_summaries FOR ALL USING (auth.uid() = user_id) WITH CHECK (auth.uid() = user_id);
CREATE POLICY "daily_goals_own" ON public.daily_goals FOR ALL USING (auth.uid() = user_id) WITH CHECK (auth.uid() = user_id);
CREATE POLICY "tasks_own" ON public.tasks FOR ALL USING (auth.uid() = user_id) WITH CHECK (auth.uid() = user_id);
CREATE POLICY "habits_own" ON public.habits FOR ALL USING (auth.uid() = user_id) WITH CHECK (auth.uid() = user_id);
CREATE POLICY "mood_entries_own" ON public.mood_entries FOR ALL USING (auth.uid() = user_id) WITH CHECK (auth.uid() = user_id);
CREATE POLICY "achievements_own" ON public.achievements FOR SELECT USING (auth.uid() = user_id);
CREATE POLICY "user_xp_own_read" ON public.user_xp FOR SELECT USING (auth.uid() = user_id);
CREATE POLICY "focus_streaks_own_read" ON public.focus_streaks FOR SELECT USING (auth.uid() = user_id);
CREATE POLICY "ai_recommendations_own" ON public.ai_recommendations FOR ALL USING (auth.uid() = user_id) WITH CHECK (auth.uid() = user_id);
CREATE POLICY "user_consents_own" ON public.user_consents FOR ALL USING (auth.uid() = user_id) WITH CHECK (auth.uid() = user_id);
CREATE POLICY "audit_events_own_read" ON public.audit_events FOR SELECT USING (auth.uid() = user_id);
CREATE POLICY "audit_events_own_insert" ON public.audit_events FOR INSERT WITH CHECK (auth.uid() = user_id);

-- Focus Rooms: visible if public, owner, or member
CREATE POLICY "focus_rooms_select" ON public.focus_rooms FOR SELECT USING (
  is_public = TRUE OR owner_id = auth.uid() OR EXISTS (
    SELECT 1 FROM public.focus_room_members m WHERE m.room_id = id AND m.user_id = auth.uid()
  )
);
CREATE POLICY "focus_rooms_insert" ON public.focus_rooms FOR INSERT WITH CHECK (owner_id = auth.uid());
CREATE POLICY "focus_rooms_update" ON public.focus_rooms FOR UPDATE USING (owner_id = auth.uid());
CREATE POLICY "focus_rooms_delete" ON public.focus_rooms FOR DELETE USING (owner_id = auth.uid());

-- Focus Room Members: visible to members of the same room
CREATE POLICY "room_members_select" ON public.focus_room_members FOR SELECT USING (
  user_id = auth.uid() OR EXISTS (
    SELECT 1 FROM public.focus_room_members m WHERE m.room_id = room_id AND m.user_id = auth.uid()
  )
);
CREATE POLICY "room_members_insert" ON public.focus_room_members FOR INSERT WITH CHECK (user_id = auth.uid());
CREATE POLICY "room_members_update_own" ON public.focus_room_members FOR UPDATE USING (user_id = auth.uid());
CREATE POLICY "room_members_delete_own" ON public.focus_room_members FOR DELETE USING (user_id = auth.uid());

-- Accountability Partners: visible to either participant
CREATE POLICY "partners_select" ON public.accountability_partners FOR SELECT USING (auth.uid() = user_id OR auth.uid() = partner_user_id);
CREATE POLICY "partners_insert" ON public.accountability_partners FOR INSERT WITH CHECK (auth.uid() = user_id);
CREATE POLICY "partners_update" ON public.accountability_partners FOR UPDATE USING (auth.uid() = user_id OR auth.uid() = partner_user_id);
CREATE POLICY "partners_delete" ON public.accountability_partners FOR DELETE USING (auth.uid() = user_id OR auth.uid() = partner_user_id);
