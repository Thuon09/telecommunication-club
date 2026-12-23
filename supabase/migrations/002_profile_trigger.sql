-- ============================================
-- 002: Auto-create a public.profiles row when a Supabase Auth user signs up
-- ============================================
-- Run this in the Supabase SQL Editor after 001_initial_schema.sql.
-- The Flutter app (lib/services/auth_service.dart) expects a profile row to
-- exist right after sign-up, so this trigger is required for login/profile
-- loading to work.

CREATE OR REPLACE FUNCTION public.handle_new_user()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_username TEXT;
BEGIN
  v_username := NULLIF(TRIM(NEW.raw_user_meta_data->>'username'), '');

  -- Avoid breaking auth sign-up when the requested username is already taken.
  IF v_username IS NOT NULL
     AND EXISTS (SELECT 1 FROM public.profiles WHERE username = v_username) THEN
    v_username := v_username || '_' || SUBSTRING(NEW.id::text, 1, 8);
  END IF;

  INSERT INTO public.profiles (id, email, username, full_name)
  VALUES (
    NEW.id,
    NEW.email,
    v_username,
    NULLIF(TRIM(NEW.raw_user_meta_data->>'full_name'), '')
  )
  ON CONFLICT (id) DO NOTHING;

  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS on_auth_user_created ON auth.users;

CREATE TRIGGER on_auth_user_created
  AFTER INSERT ON auth.users
  FOR EACH ROW EXECUTE FUNCTION public.handle_new_user();

-- Backfill profiles for users that signed up before this trigger existed.
-- username is left NULL here to avoid unique-constraint collisions; users can
-- set it from the profile screen afterwards.
INSERT INTO public.profiles (id, email, full_name)
SELECT
  u.id,
  u.email,
  NULLIF(TRIM(u.raw_user_meta_data->>'full_name'), '')
FROM auth.users u
LEFT JOIN public.profiles p ON p.id = u.id
WHERE p.id IS NULL
ON CONFLICT (id) DO NOTHING;
