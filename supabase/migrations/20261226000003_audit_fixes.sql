-- FOCUS HQ Audit Fixes:
-- 1. Fix infinite recursion in focus_room_members RLS using SECURITY DEFINER helper
-- 2. Auto-provision profile & default user rows on auth.users signup

CREATE OR REPLACE FUNCTION public.is_room_member(target_room_id UUID)
RETURNS BOOLEAN
LANGUAGE sql
SECURITY DEFINER
SET search_path = public
STABLE
AS $$
  SELECT EXISTS (
    SELECT 1
    FROM public.focus_room_members
    WHERE room_id = target_room_id AND user_id = auth.uid()
  );
$$;

DROP POLICY IF EXISTS "focus_rooms_select" ON public.focus_rooms;
CREATE POLICY "focus_rooms_select" ON public.focus_rooms FOR SELECT USING (
  is_public = TRUE OR owner_id = auth.uid() OR public.is_room_member(id)
);

DROP POLICY IF EXISTS "room_members_select" ON public.focus_room_members;
CREATE POLICY "room_members_select" ON public.focus_room_members FOR SELECT USING (
  user_id = auth.uid() OR public.is_room_member(room_id)
);

-- Auto-provision user records on signup
CREATE OR REPLACE FUNCTION public.handle_new_user()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
BEGIN
  INSERT INTO public.profiles (id, display_name)
  VALUES (NEW.id, COALESCE(NEW.raw_user_meta_data->>'display_name', 'Focus Explorer'))
  ON CONFLICT (id) DO NOTHING;

  INSERT INTO public.user_preferences (user_id) VALUES (NEW.id) ON CONFLICT (user_id) DO NOTHING;
  INSERT INTO public.user_xp (user_id) VALUES (NEW.id) ON CONFLICT (user_id) DO NOTHING;
  INSERT INTO public.focus_streaks (user_id) VALUES (NEW.id) ON CONFLICT (user_id) DO NOTHING;
  INSERT INTO public.user_consents (user_id) VALUES (NEW.id) ON CONFLICT (user_id) DO NOTHING;
  INSERT INTO public.notification_preferences (user_id) VALUES (NEW.id) ON CONFLICT (user_id) DO NOTHING;

  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS on_auth_user_created ON auth.users;
CREATE TRIGGER on_auth_user_created
  AFTER INSERT ON auth.users
  FOR EACH ROW EXECUTE FUNCTION public.handle_new_user();
