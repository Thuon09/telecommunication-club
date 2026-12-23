-- ============================================
-- 009: Security hardening (privilege escalation, spam, storage limits)
-- ============================================
-- Run this in the Supabase SQL Editor after 008_year5_semester1_curriculum.sql.
--
-- Fixes:
--   1. Any signed-in user could PATCH their own profiles row and set
--      role = 'admin' (the "Users can update own profile" RLS policy had no
--      column restrictions). The trigger below blocks that for non-admins.
--   2. Post authors could pin their own posts (is_pinned is admin-only).
--   3. Any visitor (even anonymous) could INSERT notifications for any user.
--   4. Report reporters could set admin-only columns on insert.
--   5. anon had INSERT/UPDATE/DELETE table grants (RLS blocked them, but the
--      grants should not exist in the first place).
--   6. Storage buckets had no file size / MIME type limits (e.g. SVG or huge
--      files uploaded to public buckets).

-- ---------- 1. Profiles: lock down role / email / id changes ----------
CREATE OR REPLACE FUNCTION public.guard_profile_updates()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
BEGIN
  -- SQL editor / service_role (no end-user JWT) and admins may change anything.
  IF auth.uid() IS NULL OR public.is_admin() THEN
    RETURN NEW;
  END IF;

  IF NEW.role IS DISTINCT FROM OLD.role THEN
    RAISE EXCEPTION 'Only admins can change roles' USING ERRCODE = '42501';
  END IF;

  IF NEW.email IS DISTINCT FROM OLD.email THEN
    RAISE EXCEPTION 'Email cannot be changed from the profile' USING ERRCODE = '42501';
  END IF;

  IF NEW.id IS DISTINCT FROM OLD.id THEN
    RAISE EXCEPTION 'Profile id cannot be changed' USING ERRCODE = '42501';
  END IF;

  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS guard_profile_updates ON profiles;
CREATE TRIGGER guard_profile_updates
  BEFORE UPDATE ON profiles
  FOR EACH ROW EXECUTE FUNCTION public.guard_profile_updates();

-- ---------- 2. Posts: only admins can pin / change author ----------
CREATE OR REPLACE FUNCTION public.guard_post_updates()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
BEGIN
  IF auth.uid() IS NULL OR public.is_admin() THEN
    RETURN NEW;
  END IF;

  IF NEW.is_pinned IS DISTINCT FROM OLD.is_pinned THEN
    RAISE EXCEPTION 'Only admins can pin posts' USING ERRCODE = '42501';
  END IF;

  IF NEW.author_id IS DISTINCT FROM OLD.author_id THEN
    RAISE EXCEPTION 'Post author cannot be changed' USING ERRCODE = '42501';
  END IF;

  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS guard_post_updates ON posts;
CREATE TRIGGER guard_post_updates
  BEFORE UPDATE ON posts
  FOR EACH ROW EXECUTE FUNCTION public.guard_post_updates();

-- ---------- 3. Notifications: no client-side inserts ----------
-- The app only reads / marks its own notifications as read. Notifications
-- should be created by trusted server code (service_role, Edge Functions or
-- database triggers), which bypass RLS and do not need an INSERT policy.
DROP POLICY IF EXISTS "System can create notifications" ON notifications;

-- ---------- 4. Reports: reporters can only create pending reports ----------
DROP POLICY IF EXISTS "Authenticated users can create reports" ON reports;
CREATE POLICY "Authenticated users can create reports" ON reports
  FOR INSERT TO authenticated
  WITH CHECK (
    auth.uid() = reporter_id
    AND status = 'pending'
    AND reviewed_by IS NULL
    AND reviewed_at IS NULL
    AND admin_notes IS NULL
  );

-- ---------- 5. Remove write grants from anon ----------
-- Signed-in users still have their grants from 005; RLS policies use auth.uid()
-- anyway, so nothing legitimate needs anon writes.
REVOKE INSERT, UPDATE, DELETE, TRUNCATE, REFERENCES, TRIGGER
  ON ALL TABLES IN SCHEMA public FROM anon;

ALTER DEFAULT PRIVILEGES IN SCHEMA public
  REVOKE INSERT, UPDATE, DELETE, TRUNCATE, REFERENCES, TRIGGER
  ON TABLES FROM anon;

-- ---------- 6. Storage bucket limits ----------
-- Avatars and article covers: images only, max 5 MB.
UPDATE storage.buckets
SET file_size_limit = 5242880,
    allowed_mime_types = ARRAY[
      'image/jpeg', 'image/png', 'image/webp', 'image/gif'
    ]
WHERE id IN ('avatars', 'article-covers');

-- Resources: study materials, max 50 MB. Mirrors lib/services/resource_service.dart
-- (_getAllowedExtensions + _mimeTypeFor). SVG is intentionally not allowed
-- because uploaded SVGs can contain scripts.
UPDATE storage.buckets
SET file_size_limit = 52428800,
    allowed_mime_types = ARRAY[
      'application/pdf',
      'application/msword',
      'application/vnd.openxmlformats-officedocument.wordprocessingml.document',
      'application/vnd.ms-powerpoint',
      'application/vnd.openxmlformats-officedocument.presentationml.presentation',
      'text/plain',
      'image/png', 'image/jpeg', 'image/gif', 'image/webp',
      'video/mp4', 'video/webm', 'video/quicktime', 'video/x-msvideo',
      'application/zip', 'application/vnd.rar',
      'application/octet-stream'
    ]
WHERE id = 'resources';

-- ---------- Verification ----------
-- 1) Non-admin role change must fail with "Only admins can change roles".
-- 2) As an admin, changing another user's role must still work.
-- 3) Inserting into notifications as anon/authenticated must fail.
-- 4) SELECT id, file_size_limit, allowed_mime_types FROM storage.buckets;
-- 5) SELECT grantee, privilege_type FROM information_schema.role_table_grants
--      WHERE table_schema = 'public' AND grantee = 'anon'
--      AND privilege_type <> 'SELECT';
