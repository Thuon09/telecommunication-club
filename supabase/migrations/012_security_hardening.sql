-- ============================================
-- 012: Security hardening (attachment MIME allowlist, post insert guard,
--      insert ownership checks, RPC privileges)
-- ============================================
-- Run this in the Supabase SQL Editor after
-- 011_article_attachments_and_contributor_curriculum.sql.
--
-- Fixes:
--   1. The public `article-attachments` bucket accepted any MIME type
--      (allowed_mime_types = NULL), so HTML/SVG/script files could be hosted
--      on the Supabase domain. Restrict it to the same safe allowlist used by
--      lib/utils/attachment_mime.dart.
--   2. Non-admin users could insert their own posts with is_pinned = true or
--      forged view_count values because 009 only guarded UPDATE. Add a
--      BEFORE INSERT trigger.
--   3. Article/resource insert policies only checked the role, not that
--      author_id / uploaded_by belongs to the caller. Require ownership.
--   4. admin_list_profiles() inherited EXECUTE for anon from 005's default
--      function privileges (REVOKE ... FROM PUBLIC in 010 did not remove the
--      explicit anon grant). It returns no rows to anon today because
--      is_admin() is false, but sensitive RPCs should not be callable by anon.
--      Also stop granting EXECUTE on future public functions to anon by
--      default.

-- ---------- 1. Article attachments: safe MIME allowlist ----------
-- Keep in sync with allowedArticleAttachmentMimeTypes in
-- lib/utils/attachment_mime.dart. No SVG, HTML, JavaScript, or generic
-- application/octet-stream.
UPDATE storage.buckets
SET allowed_mime_types = ARRAY[
  'application/pdf',
  'application/msword',
  'application/vnd.openxmlformats-officedocument.wordprocessingml.document',
  'application/vnd.ms-powerpoint',
  'application/vnd.openxmlformats-officedocument.presentationml.presentation',
  'application/vnd.ms-excel',
  'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
  'text/plain',
  'image/png', 'image/jpeg', 'image/gif', 'image/webp',
  'video/mp4', 'video/webm', 'video/quicktime',
  'audio/mpeg',
  'application/zip', 'application/vnd.rar', 'application/x-7z-compressed'
]
WHERE id = 'article-attachments';

-- ---------- 2. Posts: prevent self-pinning / forged stats on INSERT ----------
CREATE OR REPLACE FUNCTION public.guard_post_inserts()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
BEGIN
  -- SQL editor / service_role (no end-user JWT) and admins may set anything.
  IF auth.uid() IS NULL OR public.is_admin() THEN
    RETURN NEW;
  END IF;

  IF NEW.is_pinned IS DISTINCT FROM false THEN
    RAISE EXCEPTION 'Only admins can pin posts' USING ERRCODE = '42501';
  END IF;

  IF NEW.view_count IS DISTINCT FROM 0 THEN
    RAISE EXCEPTION 'Post view count cannot be set on insert' USING ERRCODE = '42501';
  END IF;

  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS guard_post_inserts ON public.posts;
CREATE TRIGGER guard_post_inserts
  BEFORE INSERT ON public.posts
  FOR EACH ROW EXECUTE FUNCTION public.guard_post_inserts();

-- ---------- 3. Inserts must be owned by the caller ----------
DROP POLICY IF EXISTS "Engineers and admins can create articles" ON public.articles;
CREATE POLICY "Engineers and admins can create articles" ON public.articles
  FOR INSERT TO authenticated
  WITH CHECK (
    public.has_role(ARRAY['engineer', 'admin'])
    AND author_id = auth.uid()
  );

DROP POLICY IF EXISTS "Engineers and admins can upload resources" ON public.resources;
CREATE POLICY "Engineers and admins can upload resources" ON public.resources
  FOR INSERT TO authenticated
  WITH CHECK (
    public.has_role(ARRAY['engineer', 'admin'])
    AND uploaded_by = auth.uid()
  );

-- ---------- 4. Revoke anon EXECUTE on admin RPC / future functions ----------
REVOKE ALL ON FUNCTION public.admin_list_profiles() FROM anon;

ALTER DEFAULT PRIVILEGES IN SCHEMA public
  REVOKE EXECUTE ON FUNCTIONS FROM anon;

-- ---------- Verification ----------
-- 1) Bucket limits:
--      SELECT id, public, file_size_limit, allowed_mime_types
--      FROM storage.buckets
--      WHERE id IN ('avatars', 'resources', 'article-covers', 'article-attachments');
--    Expect article-attachments to list the allowlist above (no NULL, no SVG/HTML).
-- 2) As anon, this RPC must fail with permission denied:
--      POST /rest/v1/rpc/admin_list_profiles
-- 3) As a signed-in student, inserting a post with is_pinned = true or
--    view_count > 0 must fail with "Only admins can pin posts" /
--    "Post view count cannot be set on insert".
-- 4) As an engineer, creating an article with another user's author_id (or a
--    resource with another user's uploaded_by) must fail with an RLS error.
-- 5) Verify policies:
--      SELECT policyname, cmd, qual, with_check
--      FROM pg_policies
--      WHERE schemaname = 'public'
--        AND tablename IN ('articles', 'resources', 'posts')
--      ORDER BY tablename, policyname;
