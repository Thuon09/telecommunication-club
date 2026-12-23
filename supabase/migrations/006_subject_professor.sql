-- ============================================
-- 006: Add professor name to subjects
-- ============================================
-- Lets each subject show who teaches it. After running this once, edit the
-- names in Supabase Table Editor -> subjects -> professor_name; no code change
-- is needed for future updates.
--
-- Run this in the Supabase SQL Editor after 005_grant_api_privileges.sql.

ALTER TABLE public.subjects
  ADD COLUMN IF NOT EXISTS professor_name TEXT;

COMMENT ON COLUMN public.subjects.professor_name IS
  'Name of the professor/lecturer teaching this subject (e.g. Dr. Sok Dara)';
