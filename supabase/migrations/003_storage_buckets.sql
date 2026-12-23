-- ============================================
-- 003: Storage buckets and policies used by the Flutter app
-- ============================================
-- Run this in the Supabase SQL Editor after 002_profile_trigger.sql.
-- Bucket names must match lib/config/supabase_config.dart:
--   avatars, resources, article-covers

INSERT INTO storage.buckets (id, name, public)
VALUES
  ('avatars', 'avatars', true),
  ('resources', 'resources', true),
  ('article-covers', 'article-covers', true)
ON CONFLICT (id) DO NOTHING;

-- ---------- Public read access ----------
DROP POLICY IF EXISTS "Public read avatars" ON storage.objects;
CREATE POLICY "Public read avatars" ON storage.objects
  FOR SELECT USING (bucket_id = 'avatars');

DROP POLICY IF EXISTS "Public read resources" ON storage.objects;
CREATE POLICY "Public read resources" ON storage.objects
  FOR SELECT USING (bucket_id = 'resources');

DROP POLICY IF EXISTS "Public read article covers" ON storage.objects;
CREATE POLICY "Public read article covers" ON storage.objects
  FOR SELECT USING (bucket_id = 'article-covers');

-- ---------- Avatars: each user manages their own folder <uid>/... ----------
DROP POLICY IF EXISTS "Users can upload own avatar" ON storage.objects;
CREATE POLICY "Users can upload own avatar" ON storage.objects
  FOR INSERT TO authenticated
  WITH CHECK (
    bucket_id = 'avatars'
    AND (storage.foldername(name))[1] = auth.uid()::text
  );

DROP POLICY IF EXISTS "Users can update own avatar" ON storage.objects;
CREATE POLICY "Users can update own avatar" ON storage.objects
  FOR UPDATE TO authenticated
  USING (
    bucket_id = 'avatars'
    AND (storage.foldername(name))[1] = auth.uid()::text
  )
  WITH CHECK (
    bucket_id = 'avatars'
    AND (storage.foldername(name))[1] = auth.uid()::text
  );

DROP POLICY IF EXISTS "Users can delete own avatar" ON storage.objects;
CREATE POLICY "Users can delete own avatar" ON storage.objects
  FOR DELETE TO authenticated
  USING (
    bucket_id = 'avatars'
    AND (storage.foldername(name))[1] = auth.uid()::text
  );

-- ---------- Resources: engineers and admins can upload/modify/delete ----------
DROP POLICY IF EXISTS "Engineers and admins can upload resources" ON storage.objects;
CREATE POLICY "Engineers and admins can upload resources" ON storage.objects
  FOR INSERT TO authenticated
  WITH CHECK (
    bucket_id = 'resources'
    AND EXISTS (
      SELECT 1 FROM public.profiles
      WHERE id = auth.uid() AND role IN ('engineer', 'admin')
    )
  );

DROP POLICY IF EXISTS "Engineers and admins can update resources" ON storage.objects;
CREATE POLICY "Engineers and admins can update resources" ON storage.objects
  FOR UPDATE TO authenticated
  USING (
    bucket_id = 'resources'
    AND EXISTS (
      SELECT 1 FROM public.profiles
      WHERE id = auth.uid() AND role IN ('engineer', 'admin')
    )
  )
  WITH CHECK (
    bucket_id = 'resources'
    AND EXISTS (
      SELECT 1 FROM public.profiles
      WHERE id = auth.uid() AND role IN ('engineer', 'admin')
    )
  );

DROP POLICY IF EXISTS "Engineers and admins can delete resources" ON storage.objects;
CREATE POLICY "Engineers and admins can delete resources" ON storage.objects
  FOR DELETE TO authenticated
  USING (
    bucket_id = 'resources'
    AND EXISTS (
      SELECT 1 FROM public.profiles
      WHERE id = auth.uid() AND role IN ('engineer', 'admin')
    )
  );

-- ---------- Article covers: engineers and admins can upload/modify/delete ----------
DROP POLICY IF EXISTS "Engineers and admins can upload article covers" ON storage.objects;
CREATE POLICY "Engineers and admins can upload article covers" ON storage.objects
  FOR INSERT TO authenticated
  WITH CHECK (
    bucket_id = 'article-covers'
    AND EXISTS (
      SELECT 1 FROM public.profiles
      WHERE id = auth.uid() AND role IN ('engineer', 'admin')
    )
  );

DROP POLICY IF EXISTS "Engineers and admins can update article covers" ON storage.objects;
CREATE POLICY "Engineers and admins can update article covers" ON storage.objects
  FOR UPDATE TO authenticated
  USING (
    bucket_id = 'article-covers'
    AND EXISTS (
      SELECT 1 FROM public.profiles
      WHERE id = auth.uid() AND role IN ('engineer', 'admin')
    )
  )
  WITH CHECK (
    bucket_id = 'article-covers'
    AND EXISTS (
      SELECT 1 FROM public.profiles
      WHERE id = auth.uid() AND role IN ('engineer', 'admin')
    )
  );

DROP POLICY IF EXISTS "Engineers and admins can delete article covers" ON storage.objects;
CREATE POLICY "Engineers and admins can delete article covers" ON storage.objects
  FOR DELETE TO authenticated
  USING (
    bucket_id = 'article-covers'
    AND EXISTS (
      SELECT 1 FROM public.profiles
      WHERE id = auth.uid() AND role IN ('engineer', 'admin')
    )
  );
