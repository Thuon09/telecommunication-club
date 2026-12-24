-- ============================================
-- 010: Hide profile emails from the public API
-- ============================================
-- Run this in the Supabase SQL Editor after 009_security_hardening.sql.
--
-- Previously the "Profiles are viewable by everyone" RLS policy combined with
-- table-level SELECT grants let any visitor read every profile row, including
-- the email column. RLS is row-level only, so column privileges are used here
-- to prevent public/authenticated API roles from reading profiles.email.
--
-- The Flutter app now reads the signed-in user's email from the Supabase Auth
-- session instead of the profiles table. Admins still get emails through the
-- admin-only RPC below.

-- ---------- 1. Profiles: allow reading everything except email ----------
REVOKE SELECT ON TABLE public.profiles FROM anon, authenticated;

GRANT SELECT (
  id,
  username,
  full_name,
  avatar_url,
  bio,
  role,
  academic_year,
  professional_status,
  created_at,
  updated_at
) ON TABLE public.profiles TO anon, authenticated;

-- ---------- 2. Admin-only profile list including email ----------
CREATE OR REPLACE FUNCTION public.admin_list_profiles()
RETURNS TABLE (
  id UUID,
  email TEXT,
  username TEXT,
  full_name TEXT,
  avatar_url TEXT,
  role TEXT,
  academic_year INTEGER,
  professional_status TEXT,
  created_at TIMESTAMPTZ
)
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = public
AS $$
  SELECT
    p.id,
    p.email,
    p.username,
    p.full_name,
    p.avatar_url,
    p.role,
    p.academic_year,
    p.professional_status,
    p.created_at
  FROM public.profiles p
  WHERE public.is_admin()
  ORDER BY p.created_at DESC
  LIMIT 100;
$$;

REVOKE ALL ON FUNCTION public.admin_list_profiles() FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.admin_list_profiles() TO authenticated;

-- ---------- Verification ----------
-- 1) As anon, selecting email from profiles must fail with permission denied:
--      SELECT email FROM public.profiles LIMIT 1;
-- 2) As anon/authenticated, selecting safe columns must still work:
--      SELECT id, username, full_name, avatar_url FROM public.profiles LIMIT 1;
-- 3) As an admin, calling public.admin_list_profiles() returns profile emails.
-- 4) As a non-admin, public.admin_list_profiles() returns zero rows.
