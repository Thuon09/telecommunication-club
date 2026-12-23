-- Telecom Club Database Schema (local PostgreSQL / Docker)
-- Mirrors supabase/migrations/001_initial_schema.sql so the local Docker
-- database has the same tables, policies and seed data as Supabase.

-- Enable UUID extension
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";

-- Define auth schema and a minimal auth.users table for local development
CREATE SCHEMA IF NOT EXISTS auth;

CREATE TABLE IF NOT EXISTS auth.users (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  email TEXT NOT NULL UNIQUE
);

-- Minimal stub for Supabase's auth.uid() so the RLS policies below can be
-- created on plain PostgreSQL. Local connections use the postgres superuser,
-- which bypasses RLS.
CREATE OR REPLACE FUNCTION auth.uid()
RETURNS UUID
LANGUAGE sql
STABLE
AS $$
  SELECT NULLIF(current_setting('request.jwt.claim.sub', true), '')::uuid
$$;
-- ============================================
-- 1. PROFILES TABLE (extends Supabase Auth)
-- ============================================
CREATE TABLE profiles (
  id UUID PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
  email TEXT NOT NULL UNIQUE,
  username TEXT UNIQUE,
  full_name TEXT,
  avatar_url TEXT,
  bio TEXT,
  role TEXT NOT NULL DEFAULT 'student' CHECK (role IN ('student', 'engineer', 'admin')),
  academic_year INTEGER,
  professional_status TEXT,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- Indexes
CREATE INDEX idx_profiles_username ON profiles(username);
CREATE INDEX idx_profiles_role ON profiles(role);

-- Helper functions for RLS policies.
-- SECURITY DEFINER lets them read profiles without re-triggering profiles' RLS
-- policies, which would otherwise cause "infinite recursion detected in policy".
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

-- RLS Policies
ALTER TABLE profiles ENABLE ROW LEVEL SECURITY;

-- Public read access to profiles
CREATE POLICY "Profiles are viewable by everyone" ON profiles
  FOR SELECT USING (true);

-- Users can update their own profile
CREATE POLICY "Users can update own profile" ON profiles
  FOR UPDATE USING (auth.uid() = id);

-- Admins can manage all profiles
CREATE POLICY "Admins can manage all profiles" ON profiles
  FOR ALL USING (
    public.is_admin()
  );

-- Trigger for updated_at
CREATE OR REPLACE FUNCTION update_updated_at_column()
RETURNS TRIGGER AS $$
BEGIN
  NEW.updated_at = NOW();
  RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER update_profiles_updated_at
  BEFORE UPDATE ON profiles
  FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

-- ============================================
-- 2. ACADEMIC YEARS
-- ============================================
CREATE TABLE academic_years (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  year_number INTEGER NOT NULL UNIQUE CHECK (year_number BETWEEN 1 AND 5),
  title TEXT NOT NULL,
  description TEXT,
  is_active BOOLEAN NOT NULL DEFAULT true,
  display_order INTEGER NOT NULL DEFAULT 0,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX idx_academic_years_year_number ON academic_years(year_number);

ALTER TABLE academic_years ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Academic years are viewable by everyone" ON academic_years
  FOR SELECT USING (is_active = true);

CREATE POLICY "Admins can manage academic years" ON academic_years
  FOR ALL USING (
    public.is_admin()
  );

CREATE TRIGGER update_academic_years_updated_at
  BEFORE UPDATE ON academic_years
  FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

-- ============================================
-- 3. SEMESTERS
-- ============================================
CREATE TABLE semesters (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  academic_year_id UUID NOT NULL REFERENCES academic_years(id) ON DELETE CASCADE,
  semester_number INTEGER NOT NULL CHECK (semester_number IN (1, 2)),
  title TEXT NOT NULL,
  description TEXT,
  is_active BOOLEAN NOT NULL DEFAULT true,
  display_order INTEGER NOT NULL DEFAULT 0,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  UNIQUE (academic_year_id, semester_number)
);

CREATE INDEX idx_semesters_academic_year ON semesters(academic_year_id);

ALTER TABLE semesters ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Semesters are viewable by everyone" ON semesters
  FOR SELECT USING (is_active = true);

CREATE POLICY "Admins can manage semesters" ON semesters
  FOR ALL USING (
    public.is_admin()
  );

CREATE TRIGGER update_semesters_updated_at
  BEFORE UPDATE ON semesters
  FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

-- ============================================
-- 4. SUBJECTS
-- ============================================
CREATE TABLE subjects (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  semester_id UUID NOT NULL REFERENCES semesters(id) ON DELETE CASCADE,
  code TEXT,
  title TEXT NOT NULL,
  description TEXT,
  professor_name TEXT,
  learning_objectives TEXT[],
  icon TEXT,
  image_url TEXT,
  is_active BOOLEAN NOT NULL DEFAULT true,
  display_order INTEGER NOT NULL DEFAULT 0,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX idx_subjects_semester ON subjects(semester_id);

ALTER TABLE subjects ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Subjects are viewable by everyone" ON subjects
  FOR SELECT USING (is_active = true);

CREATE POLICY "Admins can manage subjects" ON subjects
  FOR ALL USING (
    public.is_admin()
  );

CREATE TRIGGER update_subjects_updated_at
  BEFORE UPDATE ON subjects
  FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

-- ============================================
-- 5. CHAPTERS
-- ============================================
CREATE TABLE chapters (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  subject_id UUID NOT NULL REFERENCES subjects(id) ON DELETE CASCADE,
  chapter_number INTEGER NOT NULL,
  title TEXT NOT NULL,
  description TEXT,
  learning_objectives TEXT[],
  is_active BOOLEAN NOT NULL DEFAULT true,
  display_order INTEGER NOT NULL DEFAULT 0,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  UNIQUE (subject_id, chapter_number)
);

CREATE INDEX idx_chapters_subject ON chapters(subject_id);

ALTER TABLE chapters ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Chapters are viewable by everyone" ON chapters
  FOR SELECT USING (is_active = true);

CREATE POLICY "Admins can manage chapters" ON chapters
  FOR ALL USING (
    public.is_admin()
  );

CREATE TRIGGER update_chapters_updated_at
  BEFORE UPDATE ON chapters
  FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

-- ============================================
-- 6. LESSONS
-- ============================================
CREATE TABLE lessons (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  chapter_id UUID NOT NULL REFERENCES chapters(id) ON DELETE CASCADE,
  lesson_number INTEGER NOT NULL,
  title TEXT NOT NULL,
  introduction TEXT,
  content TEXT, -- Rich text/markdown content
  images TEXT[], -- Array of image URLs
  equations TEXT[], -- Array of LaTeX equations
  code_examples TEXT[], -- Array of code snippets with language
  video_urls TEXT[], -- Array of video URLs
  practice_exercises TEXT,
  "references" TEXT[] -- Renamed from "references" to avoid PostgreSQL reserved keyword conflict
,
  estimated_duration_minutes INTEGER,
  is_active BOOLEAN NOT NULL DEFAULT true,
  display_order INTEGER NOT NULL DEFAULT 0,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  UNIQUE (chapter_id, lesson_number)
);

CREATE INDEX idx_lessons_chapter ON lessons(chapter_id);

ALTER TABLE lessons ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Lessons are viewable by everyone" ON lessons
  FOR SELECT USING (is_active = true);

CREATE POLICY "Admins can manage lessons" ON lessons
  FOR ALL USING (
    public.is_admin()
  );

CREATE TRIGGER update_lessons_updated_at
  BEFORE UPDATE ON lessons
  FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

-- ============================================
-- 7. RESOURCES (Learning Materials)
-- ============================================
CREATE TYPE resource_type AS ENUM (
  'pdf', 'lecture_notes', 'presentation', 'image', 'diagram',
  'video', 'exercise', 'solution', 'code_example', 'project_document'
);

CREATE TABLE resources (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  subject_id UUID REFERENCES subjects(id) ON DELETE SET NULL,
  chapter_id UUID REFERENCES chapters(id) ON DELETE SET NULL,
  lesson_id UUID REFERENCES lessons(id) ON DELETE SET NULL,
  uploaded_by UUID NOT NULL REFERENCES profiles(id) ON DELETE CASCADE,
  title TEXT NOT NULL,
  description TEXT,
  resource_type resource_type NOT NULL,
  file_path TEXT NOT NULL, -- Supabase Storage path
  file_size BIGINT,
  mime_type TEXT,
  download_count INTEGER NOT NULL DEFAULT 0,
  is_approved BOOLEAN NOT NULL DEFAULT false,
  is_active BOOLEAN NOT NULL DEFAULT true,
  tags TEXT[],
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX idx_resources_subject ON resources(subject_id);
CREATE INDEX idx_resources_chapter ON resources(chapter_id);
CREATE INDEX idx_resources_lesson ON resources(lesson_id);
CREATE INDEX idx_resources_uploaded_by ON resources(uploaded_by);
CREATE INDEX idx_resources_type ON resources(resource_type);
CREATE INDEX idx_resources_approved ON resources(is_approved);

ALTER TABLE resources ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Approved resources are viewable by everyone" ON resources
  FOR SELECT USING (is_approved = true AND is_active = true);

CREATE POLICY "Users can view their own uploads" ON resources
  FOR SELECT USING (uploaded_by = auth.uid());

CREATE POLICY "Admins can view all resources" ON resources
  FOR SELECT USING (
    public.is_admin()
  );

CREATE POLICY "Engineers and admins can upload resources" ON resources
  FOR INSERT WITH CHECK (
    public.has_role(ARRAY['engineer', 'admin'])
  );

CREATE POLICY "Uploaders can update their resources" ON resources
  FOR UPDATE USING (uploaded_by = auth.uid());

CREATE POLICY "Admins can manage all resources" ON resources
  FOR ALL USING (
    public.is_admin()
  );

CREATE TRIGGER update_resources_updated_at
  BEFORE UPDATE ON resources
  FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

-- ============================================
-- 8. COMMUNITY POSTS
-- ============================================
CREATE TYPE post_category AS ENUM (
  'telecommunications', 'computer_networking', 'wireless_communication',
  'satellite_communication', 'optical_communication', 'electronics',
  'programming', 'mathematics', 'physics', 'iot',
  'engineering_projects', 'career_internship'
);

CREATE TABLE posts (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  author_id UUID NOT NULL REFERENCES profiles(id) ON DELETE CASCADE,
  title TEXT NOT NULL,
  content TEXT NOT NULL,
  category post_category NOT NULL,
  images TEXT[],
  attachments TEXT[],
  is_published BOOLEAN NOT NULL DEFAULT true,
  is_pinned BOOLEAN NOT NULL DEFAULT false,
  view_count INTEGER NOT NULL DEFAULT 0,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX idx_posts_author ON posts(author_id);
CREATE INDEX idx_posts_category ON posts(category);
CREATE INDEX idx_posts_created ON posts(created_at DESC);
CREATE INDEX idx_posts_published ON posts(is_published);

ALTER TABLE posts ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Published posts are viewable by everyone" ON posts
  FOR SELECT USING (is_published = true);

CREATE POLICY "Authors can view their own posts" ON posts
  FOR SELECT USING (author_id = auth.uid());

CREATE POLICY "Admins can view all posts" ON posts
  FOR SELECT USING (
    public.is_admin()
  );

CREATE POLICY "Authenticated users can create posts" ON posts
  FOR INSERT WITH CHECK (auth.uid() = author_id);

CREATE POLICY "Authors can update their posts" ON posts
  FOR UPDATE USING (author_id = auth.uid());

CREATE POLICY "Admins can manage all posts" ON posts
  FOR ALL USING (
    public.is_admin()
  );

CREATE TRIGGER update_posts_updated_at
  BEFORE UPDATE ON posts
  FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

-- ============================================
-- 9. COMMENTS
-- ============================================
CREATE TABLE comments (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  post_id UUID NOT NULL REFERENCES posts(id) ON DELETE CASCADE,
  author_id UUID NOT NULL REFERENCES profiles(id) ON DELETE CASCADE,
  parent_id UUID REFERENCES comments(id) ON DELETE CASCADE,
  content TEXT NOT NULL,
  is_edited BOOLEAN NOT NULL DEFAULT false,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX idx_comments_post ON comments(post_id);
CREATE INDEX idx_comments_author ON comments(author_id);
CREATE INDEX idx_comments_parent ON comments(parent_id);

ALTER TABLE comments ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Comments are viewable by everyone" ON comments
  FOR SELECT USING (true);

CREATE POLICY "Authenticated users can create comments" ON comments
  FOR INSERT WITH CHECK (auth.uid() = author_id);

CREATE POLICY "Authors can update their comments" ON comments
  FOR UPDATE USING (author_id = auth.uid());

CREATE POLICY "Authors and admins can delete comments" ON comments
  FOR DELETE USING (
    author_id = auth.uid() OR
    public.is_admin()
  );

CREATE TRIGGER update_comments_updated_at
  BEFORE UPDATE ON comments
  FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

-- ============================================
-- 10. TECHNICAL ARTICLES
-- ============================================
CREATE TABLE articles (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  author_id UUID NOT NULL REFERENCES profiles(id) ON DELETE CASCADE,
  title TEXT NOT NULL,
  slug TEXT NOT NULL UNIQUE,
  content TEXT NOT NULL,
  cover_image_url TEXT,
  category post_category NOT NULL,
  is_published BOOLEAN NOT NULL DEFAULT false,
  published_at TIMESTAMPTZ,
  view_count INTEGER NOT NULL DEFAULT 0,
  reading_time_minutes INTEGER,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX idx_articles_author ON articles(author_id);
CREATE INDEX idx_articles_slug ON articles(slug);
CREATE INDEX idx_articles_category ON articles(category);
CREATE INDEX idx_articles_published ON articles(is_published, published_at DESC);

ALTER TABLE articles ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Published articles are viewable by everyone" ON articles
  FOR SELECT USING (is_published = true);

CREATE POLICY "Authors can view their own articles" ON articles
  FOR SELECT USING (author_id = auth.uid());

CREATE POLICY "Admins can view all articles" ON articles
  FOR SELECT USING (
    public.is_admin()
  );

CREATE POLICY "Engineers and admins can create articles" ON articles
  FOR INSERT WITH CHECK (
    public.has_role(ARRAY['engineer', 'admin'])
  );

CREATE POLICY "Authors can update their articles" ON articles
  FOR UPDATE USING (author_id = auth.uid());

CREATE POLICY "Admins can manage all articles" ON articles
  FOR ALL USING (
    public.is_admin()
  );

CREATE TRIGGER update_articles_updated_at
  BEFORE UPDATE ON articles
  FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

-- ============================================
-- 11. LIKES
-- ============================================
CREATE TABLE likes (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  user_id UUID NOT NULL REFERENCES profiles(id) ON DELETE CASCADE,
  post_id UUID REFERENCES posts(id) ON DELETE CASCADE,
  article_id UUID REFERENCES articles(id) ON DELETE CASCADE,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  CONSTRAINT one_like_per_user_per_post UNIQUE (user_id, post_id),
  CONSTRAINT one_like_per_user_per_article UNIQUE (user_id, article_id),
  CONSTRAINT like_target CHECK (
    (post_id IS NOT NULL AND article_id IS NULL) OR
    (post_id IS NULL AND article_id IS NOT NULL)
  )
);

CREATE INDEX idx_likes_user ON likes(user_id);
CREATE INDEX idx_likes_post ON likes(post_id);
CREATE INDEX idx_likes_article ON likes(article_id);

ALTER TABLE likes ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Likes are viewable by everyone" ON likes
  FOR SELECT USING (true);

CREATE POLICY "Authenticated users can like" ON likes
  FOR INSERT WITH CHECK (auth.uid() = user_id);

CREATE POLICY "Users can remove their own likes" ON likes
  FOR DELETE USING (user_id = auth.uid());

-- ============================================
-- 12. RATINGS (for articles)
-- ============================================
CREATE TABLE ratings (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  user_id UUID NOT NULL REFERENCES profiles(id) ON DELETE CASCADE,
  article_id UUID NOT NULL REFERENCES articles(id) ON DELETE CASCADE,
  rating INTEGER NOT NULL CHECK (rating BETWEEN 1 AND 5),
  review TEXT,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  UNIQUE (user_id, article_id)
);

CREATE INDEX idx_ratings_article ON ratings(article_id);
CREATE INDEX idx_ratings_user ON ratings(user_id);

ALTER TABLE ratings ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Ratings are viewable by everyone" ON ratings
  FOR SELECT USING (true);

CREATE POLICY "Authenticated users can rate" ON ratings
  FOR INSERT WITH CHECK (auth.uid() = user_id);

CREATE POLICY "Users can update their ratings" ON ratings
  FOR UPDATE USING (user_id = auth.uid());

-- ============================================
-- 13. BOOKMARKS
-- ============================================
CREATE TABLE bookmarks (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  user_id UUID NOT NULL REFERENCES profiles(id) ON DELETE CASCADE,
  post_id UUID REFERENCES posts(id) ON DELETE CASCADE,
  article_id UUID REFERENCES articles(id) ON DELETE CASCADE,
  resource_id UUID REFERENCES resources(id) ON DELETE CASCADE,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  CONSTRAINT one_bookmark_per_item CHECK (
    (post_id IS NOT NULL AND article_id IS NULL AND resource_id IS NULL) OR
    (post_id IS NULL AND article_id IS NOT NULL AND resource_id IS NULL) OR
    (post_id IS NULL AND article_id IS NULL AND resource_id IS NOT NULL)
  )
);

CREATE INDEX idx_bookmarks_user ON bookmarks(user_id);
CREATE INDEX idx_bookmarks_post ON bookmarks(post_id);
CREATE INDEX idx_bookmarks_article ON bookmarks(article_id);
CREATE INDEX idx_bookmarks_resource ON bookmarks(resource_id);

ALTER TABLE bookmarks ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Users can view their bookmarks" ON bookmarks
  FOR SELECT USING (user_id = auth.uid());

CREATE POLICY "Users can manage their bookmarks" ON bookmarks
  FOR ALL USING (user_id = auth.uid());

-- ============================================
-- 14. REPORTS
-- ============================================
CREATE TABLE reports (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  reporter_id UUID NOT NULL REFERENCES profiles(id) ON DELETE CASCADE,
  post_id UUID REFERENCES posts(id) ON DELETE CASCADE,
  comment_id UUID REFERENCES comments(id) ON DELETE CASCADE,
  article_id UUID REFERENCES articles(id) ON DELETE CASCADE,
  reason TEXT NOT NULL,
  status TEXT NOT NULL DEFAULT 'pending' CHECK (status IN ('pending', 'reviewed', 'resolved', 'dismissed')),
  admin_notes TEXT,
  reviewed_by UUID REFERENCES profiles(id) ON DELETE SET NULL,
  reviewed_at TIMESTAMPTZ,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX idx_reports_status ON reports(status);
CREATE INDEX idx_reports_post ON reports(post_id);
CREATE INDEX idx_reports_comment ON reports(comment_id);
CREATE INDEX idx_reports_article ON reports(article_id);

ALTER TABLE reports ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Reporters can view their reports" ON reports
  FOR SELECT USING (reporter_id = auth.uid());

CREATE POLICY "Admins can view all reports" ON reports
  FOR SELECT USING (
    public.is_admin()
  );

CREATE POLICY "Authenticated users can create reports" ON reports
  FOR INSERT WITH CHECK (auth.uid() = reporter_id);

CREATE POLICY "Admins can manage reports" ON reports
  FOR UPDATE USING (
    public.is_admin()
  );

-- ============================================
-- 15. NOTIFICATIONS
-- ============================================
CREATE TABLE notifications (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  user_id UUID NOT NULL REFERENCES profiles(id) ON DELETE CASCADE,
  type TEXT NOT NULL,
  title TEXT NOT NULL,
  message TEXT,
  related_id UUID,
  related_type TEXT,
  is_read BOOLEAN NOT NULL DEFAULT false,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX idx_notifications_user ON notifications(user_id);
CREATE INDEX idx_notifications_read ON notifications(is_read);
CREATE INDEX idx_notifications_created ON notifications(created_at DESC);

ALTER TABLE notifications ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Users can view their notifications" ON notifications
  FOR SELECT USING (user_id = auth.uid());

CREATE POLICY "Users can update their notifications" ON notifications
  FOR UPDATE USING (user_id = auth.uid());

CREATE POLICY "System can create notifications" ON notifications
  FOR INSERT WITH CHECK (true);

-- ============================================
-- 16. LESSON PROGRESS
-- ============================================
CREATE TABLE lesson_progress (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  user_id UUID NOT NULL REFERENCES profiles(id) ON DELETE CASCADE,
  lesson_id UUID NOT NULL REFERENCES lessons(id) ON DELETE CASCADE,
  completed BOOLEAN NOT NULL DEFAULT false,
  progress_percentage INTEGER NOT NULL DEFAULT 0 CHECK (progress_percentage BETWEEN 0 AND 100),
  last_position TEXT, -- JSON for video/audio position
  completed_at TIMESTAMPTZ,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  UNIQUE (user_id, lesson_id)
);

CREATE INDEX idx_lesson_progress_user ON lesson_progress(user_id);
CREATE INDEX idx_lesson_progress_lesson ON lesson_progress(lesson_id);

ALTER TABLE lesson_progress ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Users can view their progress" ON lesson_progress
  FOR SELECT USING (user_id = auth.uid());

CREATE POLICY "Users can manage their progress" ON lesson_progress
  FOR ALL USING (user_id = auth.uid());

CREATE TRIGGER update_lesson_progress_updated_at
  BEFORE UPDATE ON lesson_progress
  FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

-- ============================================
-- SEED DATA: Academic Years
-- ============================================
INSERT INTO academic_years (year_number, title, description, display_order) VALUES
  (1, 'Year 1 – Foundation Studies', 'Fundamental engineering mathematics, physics, and introductory computer science', 1),
  (2, 'Year 2 – Foundation Studies', 'Advanced mathematics, circuits, electronics, and programming fundamentals', 2),
  (3, 'Year 3 – Telecommunication & Network Engineering', 'Core telecommunications subjects: EM fields, networks, filters, microcontrollers', 3),
  (4, 'Year 4 – Telecommunication & Network Engineering', 'Advanced: communications, DSP, microwave, networking, security, wireless', 4),
  (5, 'Year 5 – Telecommunication & Network Engineering', 'Specialization: optical, network admin, embedded systems, project management', 5);

-- ============================================
-- SEED DATA: Semesters for Years 1, 2, 4
-- ============================================
-- Year 1 Semesters
INSERT INTO semesters (academic_year_id, semester_number, title, description, display_order)
SELECT id, 1, 'Semester 1', 'Engineering Mathematics I, Physics I, Chemistry, Languages, CS Intro, Technical Drawing', 1
FROM academic_years WHERE year_number = 1;

INSERT INTO semesters (academic_year_id, semester_number, title, description, display_order)
SELECT id, 2, 'Semester 2', 'Engineering Mathematics II, Physics II, Electrical Fundamentals, Languages, C/C++, Management Intro', 2
FROM academic_years WHERE year_number = 1;

-- Year 2 Semesters
INSERT INTO semesters (academic_year_id, semester_number, title, description, display_order)
SELECT id, 1, 'Semester 1', 'Calculus, Linear Algebra, Probability, Mechanics, Circuits, Electronics, Languages', 1
FROM academic_years WHERE year_number = 2;

INSERT INTO semesters (academic_year_id, semester_number, title, description, display_order)
SELECT id, 2, 'Semester 2', 'Discrete Math, Differential Equations, EM Fundamentals, Signals, Digital Logic, Programming, Economics', 2
FROM academic_years WHERE year_number = 2;

-- Year 4 Semesters
INSERT INTO semesters (academic_year_id, semester_number, title, description, display_order)
SELECT id, 1, 'Semester 1', 'Analog/Digital Comm, Digital Circuits, DSP, Internship, Microwave, Mobile Apps, TCP/IP', 1
FROM academic_years WHERE year_number = 4;

INSERT INTO semesters (academic_year_id, semester_number, title, description, display_order)
SELECT id, 2, 'Semester 2', 'Electronic Workshop, Entrepreneurship, Info Theory, IoT/Cloud, Network Security, Numerical Methods, Routing, Wireless', 2
FROM academic_years WHERE year_number = 4;

-- Year 3 Semesters (configurable - placeholder)
INSERT INTO semesters (academic_year_id, semester_number, title, description, display_order, is_active)
SELECT id, 1, 'Semester 1', 'To be configured by admin', 1, false
FROM academic_years WHERE year_number = 3;

INSERT INTO semesters (academic_year_id, semester_number, title, description, display_order, is_active)
SELECT id, 2, 'Semester 2', 'Discrete Mathematics, French, OOP, English, Electromagnetic Field and Waveform, Introduction to Computer Networks, Filter Design, Random Process, Microcontroller and Sensors', 2, true
FROM academic_years WHERE year_number = 3;

-- Year 5 Semesters (configurable - placeholder)
INSERT INTO semesters (academic_year_id, semester_number, title, description, display_order, is_active)
SELECT id, 1, 'Semester 1', 'To be configured by admin', 1, false
FROM academic_years WHERE year_number = 5;

INSERT INTO semesters (academic_year_id, semester_number, title, description, display_order, is_active)
SELECT id, 2, 'Semester 2', 'To be configured by admin', 2, false
FROM academic_years WHERE year_number = 5;

-- ============================================
-- SEED DATA: Subjects for Year 1 Semester 1
-- ============================================
INSERT INTO subjects (semester_id, code, title, description, display_order)
SELECT id, 'ENG-MATH-101', 'Engineering Mathematics I', 'Calculus, differential equations, and linear algebra for engineering', 1
FROM semesters WHERE academic_year_id = (SELECT id FROM academic_years WHERE year_number = 1) AND semester_number = 1;

INSERT INTO subjects (semester_id, code, title, description, display_order)
SELECT id, 'PHYS-101', 'Physics I', 'Classical mechanics, thermodynamics, and waves', 2
FROM semesters WHERE academic_year_id = (SELECT id FROM academic_years WHERE year_number = 1) AND semester_number = 1;

INSERT INTO subjects (semester_id, code, title, description, display_order)
SELECT id, 'CHEM-101', 'Chemistry', 'General chemistry for engineers', 3
FROM semesters WHERE academic_year_id = (SELECT id FROM academic_years WHERE year_number = 1) AND semester_number = 1;

INSERT INTO subjects (semester_id, code, title, description, display_order)
SELECT id, 'LANG-FR-101', 'French', 'Technical French for engineers', 4
FROM semesters WHERE academic_year_id = (SELECT id FROM academic_years WHERE year_number = 1) AND semester_number = 1;

INSERT INTO subjects (semester_id, code, title, description, display_order)
SELECT id, 'LANG-EN-101', 'English', 'Technical English communication', 5
FROM semesters WHERE academic_year_id = (SELECT id FROM academic_years WHERE year_number = 1) AND semester_number = 1;

INSERT INTO subjects (semester_id, code, title, description, display_order)
SELECT id, 'CS-101', 'Introduction to Computer Science', 'Programming basics, algorithms, and data structures', 6
FROM semesters WHERE academic_year_id = (SELECT id FROM academic_years WHERE year_number = 1) AND semester_number = 1;

INSERT INTO subjects (semester_id, code, title, description, display_order)
SELECT id, 'ENG-DRAW-101', 'Technical Drawing', 'Engineering graphics and CAD fundamentals', 7
FROM semesters WHERE academic_year_id = (SELECT id FROM academic_years WHERE year_number = 1) AND semester_number = 1;

-- ============================================
-- SEED DATA: Subjects for Year 1 Semester 2
-- ============================================
INSERT INTO subjects (semester_id, code, title, description, display_order)
SELECT id, 'ENG-MATH-102', 'Engineering Mathematics II', 'Advanced calculus, vector analysis, and complex variables', 1
FROM semesters WHERE academic_year_id = (SELECT id FROM academic_years WHERE year_number = 1) AND semester_number = 2;

INSERT INTO subjects (semester_id, code, title, description, display_order)
SELECT id, 'PHYS-102', 'Physics II', 'Electromagnetism, optics, and modern physics', 2
FROM semesters WHERE academic_year_id = (SELECT id FROM academic_years WHERE year_number = 1) AND semester_number = 2;

INSERT INTO subjects (semester_id, code, title, description, display_order)
SELECT id, 'ELEC-FUND-101', 'Electrical Fundamentals', 'DC/AC circuits, basic components, and measurements', 3
FROM semesters WHERE academic_year_id = (SELECT id FROM academic_years WHERE year_number = 1) AND semester_number = 2;

INSERT INTO subjects (semester_id, code, title, description, display_order)
SELECT id, 'LANG-FR-102', 'French', 'Advanced technical French', 4
FROM semesters WHERE academic_year_id = (SELECT id FROM academic_years WHERE year_number = 1) AND semester_number = 2;

INSERT INTO subjects (semester_id, code, title, description, display_order)
SELECT id, 'LANG-EN-102', 'English', 'Advanced technical English', 5
FROM semesters WHERE academic_year_id = (SELECT id FROM academic_years WHERE year_number = 1) AND semester_number = 2;

INSERT INTO subjects (semester_id, code, title, description, display_order)
SELECT id, 'CS-102', 'Programming Fundamentals (C/C++)', 'Structured programming, pointers, memory management', 6
FROM semesters WHERE academic_year_id = (SELECT id FROM academic_years WHERE year_number = 1) AND semester_number = 2;

INSERT INTO subjects (semester_id, code, title, description, display_order)
SELECT id, 'MGMT-101', 'Introduction to Management', 'Engineering management and organizational behavior basics', 7
FROM semesters WHERE academic_year_id = (SELECT id FROM academic_years WHERE year_number = 1) AND semester_number = 2;

-- ============================================
-- SEED DATA: Subjects for Year 2 Semester 1
-- ============================================
INSERT INTO subjects (semester_id, code, title, description, display_order)
SELECT id, 'MATH-201', 'Calculus', 'Multivariable calculus and applications', 1
FROM semesters WHERE academic_year_id = (SELECT id FROM academic_years WHERE year_number = 2) AND semester_number = 1;

INSERT INTO subjects (semester_id, code, title, description, display_order)
SELECT id, 'MATH-202', 'Linear Algebra', 'Vector spaces, eigenvalues, and matrix decompositions', 2
FROM semesters WHERE academic_year_id = (SELECT id FROM academic_years WHERE year_number = 2) AND semester_number = 1;

INSERT INTO subjects (semester_id, code, title, description, display_order)
SELECT id, 'MATH-203', 'Probability and Statistics', 'Random variables, distributions, and statistical inference', 3
FROM semesters WHERE academic_year_id = (SELECT id FROM academic_years WHERE year_number = 2) AND semester_number = 1;

INSERT INTO subjects (semester_id, code, title, description, display_order)
SELECT id, 'MECH-201', 'Mechanics', 'Statics, dynamics, and strength of materials', 4
FROM semesters WHERE academic_year_id = (SELECT id FROM academic_years WHERE year_number = 2) AND semester_number = 1;

INSERT INTO subjects (semester_id, code, title, description, display_order)
SELECT id, 'ELEC-201', 'Electrical Circuits', 'Circuit analysis, theorems, and frequency response', 5
FROM semesters WHERE academic_year_id = (SELECT id FROM academic_years WHERE year_number = 2) AND semester_number = 1;

INSERT INTO subjects (semester_id, code, title, description, display_order)
SELECT id, 'ELEC-202', 'Electronics Fundamentals', 'Diodes, transistors, amplifiers, and basic circuits', 6
FROM semesters WHERE academic_year_id = (SELECT id FROM academic_years WHERE year_number = 2) AND semester_number = 1;

INSERT INTO subjects (semester_id, code, title, description, display_order)
SELECT id, 'LANG-FR-201', 'French', 'Technical French for telecom', 7
FROM semesters WHERE academic_year_id = (SELECT id FROM academic_years WHERE year_number = 2) AND semester_number = 1;

INSERT INTO subjects (semester_id, code, title, description, display_order)
SELECT id, 'LANG-EN-201', 'English', 'Technical English for telecom', 8
FROM semesters WHERE academic_year_id = (SELECT id FROM academic_years WHERE year_number = 2) AND semester_number = 1;

-- ============================================
-- SEED DATA: Subjects for Year 2 Semester 2
-- ============================================
INSERT INTO subjects (semester_id, code, title, description, display_order)
SELECT id, 'MATH-204', 'Discrete Mathematics', 'Logic, sets, graphs, and combinatorics', 1
FROM semesters WHERE academic_year_id = (SELECT id FROM academic_years WHERE year_number = 2) AND semester_number = 2;

INSERT INTO subjects (semester_id, code, title, description, display_order)
SELECT id, 'MATH-205', 'Differential Equations', 'ODEs, PDEs, and engineering applications', 2
FROM semesters WHERE academic_year_id = (SELECT id FROM academic_years WHERE year_number = 2) AND semester_number = 2;

INSERT INTO subjects (semester_id, code, title, description, display_order)
SELECT id, 'EM-201', 'Electromagnetics Fundamentals', 'Maxwell equations, wave propagation, transmission lines', 3
FROM semesters WHERE academic_year_id = (SELECT id FROM academic_years WHERE year_number = 2) AND semester_number = 2;

INSERT INTO subjects (semester_id, code, title, description, display_order)
SELECT id, 'SIG-201', 'Signals and Systems Fundamentals', 'Continuous/discrete signals, Fourier, Laplace, Z-transforms', 4
FROM semesters WHERE academic_year_id = (SELECT id FROM academic_years WHERE year_number = 2) AND semester_number = 2;

INSERT INTO subjects (semester_id, code, title, description, display_order)
SELECT id, 'DIG-201', 'Digital Logic Fundamentals', 'Boolean algebra, combinational/sequential logic, HDL basics', 5
FROM semesters WHERE academic_year_id = (SELECT id FROM academic_years WHERE year_number = 2) AND semester_number = 2;

INSERT INTO subjects (semester_id, code, title, description, display_order)
SELECT id, 'CS-202', 'Computer Programming', 'Advanced programming, OOP, and data structures', 6
FROM semesters WHERE academic_year_id = (SELECT id FROM academic_years WHERE year_number = 2) AND semester_number = 2;

INSERT INTO subjects (semester_id, code, title, description, display_order)
SELECT id, 'ECON-201', 'Engineering Economics and Management', 'Project evaluation, cost analysis, and management', 7
FROM semesters WHERE academic_year_id = (SELECT id FROM academic_years WHERE year_number = 2) AND semester_number = 2;

INSERT INTO subjects (semester_id, code, title, description, display_order)
SELECT id, 'LANG-202', 'French / English', 'Advanced technical communication', 8
FROM semesters WHERE academic_year_id = (SELECT id FROM academic_years WHERE year_number = 2) AND semester_number = 2;

-- ============================================
-- SEED DATA: Subjects for Year 3 Semester 2
-- ============================================
INSERT INTO subjects (semester_id, code, title, description, display_order)
SELECT id, 'MATH-301', 'Discrete Mathematics', 'Logic, sets, graphs, combinatorics and proof techniques', 1
FROM semesters WHERE academic_year_id = (SELECT id FROM academic_years WHERE year_number = 3) AND semester_number = 2;

INSERT INTO subjects (semester_id, code, title, description, display_order)
SELECT id, 'LANG-FR-301', 'French', 'Technical French for engineering students', 2
FROM semesters WHERE academic_year_id = (SELECT id FROM academic_years WHERE year_number = 3) AND semester_number = 2;

INSERT INTO subjects (semester_id, code, title, description, display_order)
SELECT id, 'CS-301', 'Object-Oriented Programming (OOP)', 'Classes, objects, inheritance, polymorphism and object-oriented design', 3
FROM semesters WHERE academic_year_id = (SELECT id FROM academic_years WHERE year_number = 3) AND semester_number = 2;

INSERT INTO subjects (semester_id, code, title, description, display_order)
SELECT id, 'LANG-EN-301', 'English', 'Technical English communication for telecom engineers', 4
FROM semesters WHERE academic_year_id = (SELECT id FROM academic_years WHERE year_number = 3) AND semester_number = 2;

INSERT INTO subjects (semester_id, code, title, description, display_order)
SELECT id, 'EM-301', 'Electromagnetic Field and Waveform', 'Maxwell equations, electromagnetic waves, transmission lines and waveguides', 5
FROM semesters WHERE academic_year_id = (SELECT id FROM academic_years WHERE year_number = 3) AND semester_number = 2;

INSERT INTO subjects (semester_id, code, title, description, display_order)
SELECT id, 'NET-301', 'Introduction to Computer Networks', 'Network layers, TCP/IP model, addressing, routing and switching basics', 6
FROM semesters WHERE academic_year_id = (SELECT id FROM academic_years WHERE year_number = 3) AND semester_number = 2;

INSERT INTO subjects (semester_id, code, title, description, display_order)
SELECT id, 'FIL-301', 'Filter Design', 'Analog and digital filter design, frequency response and implementation', 7
FROM semesters WHERE academic_year_id = (SELECT id FROM academic_years WHERE year_number = 3) AND semester_number = 2;

INSERT INTO subjects (semester_id, code, title, description, display_order)
SELECT id, 'RAND-301', 'Random Process', 'Probability, random variables, stochastic processes and noise', 8
FROM semesters WHERE academic_year_id = (SELECT id FROM academic_years WHERE year_number = 3) AND semester_number = 2;

INSERT INTO subjects (semester_id, code, title, description, display_order)
SELECT id, 'MCU-301', 'Microcontroller and Sensors', 'Microcontroller architecture, embedded C, sensors and interfacing', 9
FROM semesters WHERE academic_year_id = (SELECT id FROM academic_years WHERE year_number = 3) AND semester_number = 2;

-- ============================================
-- SEED DATA: Subjects for Year 4 Semester 1
-- ============================================
INSERT INTO subjects (semester_id, code, title, description, display_order)
SELECT id, 'COMM-401', 'Analog and Digital Communication', 'Modulation, demodulation, and communication system design', 1
FROM semesters WHERE academic_year_id = (SELECT id FROM academic_years WHERE year_number = 4) AND semester_number = 1;

INSERT INTO subjects (semester_id, code, title, description, display_order)
SELECT id, 'DIG-401', 'Digital Circuit Design', 'VLSI design, FPGA, and digital system architecture', 2
FROM semesters WHERE academic_year_id = (SELECT id FROM academic_years WHERE year_number = 4) AND semester_number = 1;

INSERT INTO subjects (semester_id, code, title, description, display_order)
SELECT id, 'DSP-401', 'Digital Signal Processing', 'DFT, FFT, filter design, and DSP applications', 3
FROM semesters WHERE academic_year_id = (SELECT id FROM academic_years WHERE year_number = 4) AND semester_number = 1;

INSERT INTO subjects (semester_id, code, title, description, display_order)
SELECT id, 'INT-401', 'Internship Report', 'Industrial training documentation and presentation', 4
FROM semesters WHERE academic_year_id = (SELECT id FROM academic_years WHERE year_number = 4) AND semester_number = 1;

INSERT INTO subjects (semester_id, code, title, description, display_order)
SELECT id, 'MW-401', 'Microwave Circuit and Antenna', 'Microwave components, antennas, and link design', 5
FROM semesters WHERE academic_year_id = (SELECT id FROM academic_years WHERE year_number = 4) AND semester_number = 1;

INSERT INTO subjects (semester_id, code, title, description, display_order)
SELECT id, 'MOB-401', 'Mobile Application', 'Mobile app development for telecom applications', 6
FROM semesters WHERE academic_year_id = (SELECT id FROM academic_years WHERE year_number = 4) AND semester_number = 1;

INSERT INTO subjects (semester_id, code, title, description, display_order)
SELECT id, 'NET-401', 'TCP/IP and Internet', 'Internet protocols, routing, and network services', 7
FROM semesters WHERE academic_year_id = (SELECT id FROM academic_years WHERE year_number = 4) AND semester_number = 1;

-- ============================================
-- SEED DATA: Subjects for Year 4 Semester 2
-- ============================================
INSERT INTO subjects (semester_id, code, title, description, display_order)
SELECT id, 'ELW-401', 'Electronic Workshop', 'PCB design, assembly, testing, and debugging', 1
FROM semesters WHERE academic_year_id = (SELECT id FROM academic_years WHERE year_number = 4) AND semester_number = 2;

INSERT INTO subjects (semester_id, code, title, description, display_order)
SELECT id, 'ENT-401', 'Entrepreneurship', 'Tech startup fundamentals and business planning', 2
FROM semesters WHERE academic_year_id = (SELECT id FROM academic_years WHERE year_number = 4) AND semester_number = 2;

INSERT INTO subjects (semester_id, code, title, description, display_order)
SELECT id, 'IT-401', 'Information Theory', 'Entropy, channel capacity, coding theorems', 3
FROM semesters WHERE academic_year_id = (SELECT id FROM academic_years WHERE year_number = 4) AND semester_number = 2;

INSERT INTO subjects (semester_id, code, title, description, display_order)
SELECT id, 'IOT-401', 'IoT and Cloud Technology', 'IoT architectures, protocols, and cloud platforms', 4
FROM semesters WHERE academic_year_id = (SELECT id FROM academic_years WHERE year_number = 4) AND semester_number = 2;

INSERT INTO subjects (semester_id, code, title, description, display_order)
SELECT id, 'SEC-401', 'Network Security', 'Cryptography, authentication, firewalls, and secure protocols', 5
FROM semesters WHERE academic_year_id = (SELECT id FROM academic_years WHERE year_number = 4) AND semester_number = 2;

INSERT INTO subjects (semester_id, code, title, description, display_order)
SELECT id, 'NUM-401', 'Numerical Method and Control', 'Numerical analysis and control systems', 6
FROM semesters WHERE academic_year_id = (SELECT id FROM academic_years WHERE year_number = 4) AND semester_number = 2;

INSERT INTO subjects (semester_id, code, title, description, display_order)
SELECT id, 'NET-402', 'Routing and Switching', 'Advanced routing protocols, switching, and network design', 7
FROM semesters WHERE academic_year_id = (SELECT id FROM academic_years WHERE year_number = 4) AND semester_number = 2;

INSERT INTO subjects (semester_id, code, title, description, display_order)
SELECT id, 'WIR-401', 'Wireless Communications', 'Cellular systems, propagation, and wireless standards', 8
FROM semesters WHERE academic_year_id = (SELECT id FROM academic_years WHERE year_number = 4) AND semester_number = 2;

-- ============================================
-- SEED DATA: Subjects for Year 5 (placeholder - configurable)
-- ============================================
-- Year 5 subjects will be added by admin via dashboard
