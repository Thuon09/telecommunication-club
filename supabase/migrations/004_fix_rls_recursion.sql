-- ============================================
-- 004: Fix RLS infinite recursion on profiles
-- ============================================
-- Admin/role policies that queried public.profiles inside a policy on
-- public.profiles (and other tables) caused:
--   ERROR 42P17: infinite recursion detected in policy for relation "profiles"
--
-- Run this in the Supabase SQL Editor after 003_storage_buckets.sql.
-- 001_initial_schema.sql has also been updated so fresh installs do not need it.

CREATE OR REPLACE FUNCTION public.is_admin()
RETURNS BOOLEAN
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = public
AS $$
  SELECT EXISTS (
    SELECT 1 FROM public.profiles
    WHERE id = auth.uid() AND role = 'admin'
  );
$$;

CREATE OR REPLACE FUNCTION public.has_role(allowed_roles TEXT[])
RETURNS BOOLEAN
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = public
AS $$
  SELECT EXISTS (
    SELECT 1 FROM public.profiles
    WHERE id = auth.uid() AND role = ANY(allowed_roles)
  );
$$;

DO $$
BEGIN
  IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'anon') THEN
    GRANT EXECUTE ON FUNCTION public.is_admin() TO anon;
    GRANT EXECUTE ON FUNCTION public.has_role(TEXT[]) TO anon;
  END IF;
  IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'authenticated') THEN
    GRANT EXECUTE ON FUNCTION public.is_admin() TO authenticated;
    GRANT EXECUTE ON FUNCTION public.has_role(TEXT[]) TO authenticated;
  END IF;
END $$;

-- profiles
DROP POLICY IF EXISTS "Admins can manage all profiles" ON profiles;
CREATE POLICY "Admins can manage all profiles" ON profiles
  FOR ALL USING (
    public.is_admin()
  );

-- academic_years
DROP POLICY IF EXISTS "Admins can manage academic years" ON academic_years;
CREATE POLICY "Admins can manage academic years" ON academic_years
  FOR ALL USING (
    public.is_admin()
  );

-- semesters
DROP POLICY IF EXISTS "Admins can manage semesters" ON semesters;
CREATE POLICY "Admins can manage semesters" ON semesters
  FOR ALL USING (
    public.is_admin()
  );

-- subjects
DROP POLICY IF EXISTS "Admins can manage subjects" ON subjects;
CREATE POLICY "Admins can manage subjects" ON subjects
  FOR ALL USING (
    public.is_admin()
  );

-- chapters
DROP POLICY IF EXISTS "Admins can manage chapters" ON chapters;
CREATE POLICY "Admins can manage chapters" ON chapters
  FOR ALL USING (
    public.is_admin()
  );

-- lessons
DROP POLICY IF EXISTS "Admins can manage lessons" ON lessons;
CREATE POLICY "Admins can manage lessons" ON lessons
  FOR ALL USING (
    public.is_admin()
  );

-- resources
DROP POLICY IF EXISTS "Admins can view all resources" ON resources;
CREATE POLICY "Admins can view all resources" ON resources
  FOR SELECT USING (
    public.is_admin()
  );

DROP POLICY IF EXISTS "Engineers and admins can upload resources" ON resources;
CREATE POLICY "Engineers and admins can upload resources" ON resources
  FOR INSERT WITH CHECK (
    public.has_role(ARRAY['engineer', 'admin'])
  );

DROP POLICY IF EXISTS "Admins can manage all resources" ON resources;
CREATE POLICY "Admins can manage all resources" ON resources
  FOR ALL USING (
    public.is_admin()
  );

-- posts
DROP POLICY IF EXISTS "Admins can view all posts" ON posts;
CREATE POLICY "Admins can view all posts" ON posts
  FOR SELECT USING (
    public.is_admin()
  );

DROP POLICY IF EXISTS "Admins can manage all posts" ON posts;
CREATE POLICY "Admins can manage all posts" ON posts
  FOR ALL USING (
    public.is_admin()
  );

-- comments
DROP POLICY IF EXISTS "Authors and admins can delete comments" ON comments;
CREATE POLICY "Authors and admins can delete comments" ON comments
  FOR DELETE USING (
    author_id = auth.uid() OR
    public.is_admin()
  );

-- articles
DROP POLICY IF EXISTS "Admins can view all articles" ON articles;
CREATE POLICY "Admins can view all articles" ON articles
  FOR SELECT USING (
    public.is_admin()
  );

DROP POLICY IF EXISTS "Engineers and admins can create articles" ON articles;
CREATE POLICY "Engineers and admins can create articles" ON articles
  FOR INSERT WITH CHECK (
    public.has_role(ARRAY['engineer', 'admin'])
  );

DROP POLICY IF EXISTS "Admins can manage all articles" ON articles;
CREATE POLICY "Admins can manage all articles" ON articles
  FOR ALL USING (
    public.is_admin()
  );

-- reports
DROP POLICY IF EXISTS "Admins can view all reports" ON reports;
CREATE POLICY "Admins can view all reports" ON reports
  FOR SELECT USING (
    public.is_admin()
  );

DROP POLICY IF EXISTS "Admins can manage reports" ON reports;
CREATE POLICY "Admins can manage reports" ON reports
  FOR UPDATE USING (
    public.is_admin()
  );
