-- ============================================
-- 011: Article attachments & comments, author deletion,
--      and engineer curriculum management (chapters & lessons)
-- ============================================
-- Run this in the Supabase SQL Editor after 010_hide_profile_emails.sql.
--
-- What this migration adds:
--   1. `articles.attachments` JSONB list so authors can attach any file type
--      (PDF, PPTX, PNG, JPG, ZIP, etc.) to an article.
--   2. Public `article-attachments` storage bucket (50 MB limit per file,
--      all MIME types allowed). Engineers/admins can upload/update/delete.
--   3. Article authors can delete their own articles (previously only admins).
--   4. Comments can target articles as well as posts:
--        - new nullable `comments.article_id` FK -> articles(id)
--        - `comments.post_id` becomes nullable
--        - check constraint: exactly one of post_id / article_id is set
--   5. Engineers and admins can create, update and delete chapters and
--      lessons (previously only admins could, even though the UI exposes the
--      chapter/lesson editors to engineers too).

-- ---------- 1. Article attachments column ----------
ALTER TABLE public.articles
  ADD COLUMN IF NOT EXISTS attachments JSONB NOT NULL DEFAULT '[]'::jsonb;

-- ---------- 2. Article attachments storage bucket ----------
-- 50 MB per file, any file type (allowed_mime_types = NULL).
INSERT INTO storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
VALUES ('article-attachments', 'article-attachments', true, 52428800, NULL)
ON CONFLICT (id) DO UPDATE
SET public = EXCLUDED.public,
    file_size_limit = EXCLUDED.file_size_limit,
    allowed_mime_types = EXCLUDED.allowed_mime_types;

DROP POLICY IF EXISTS "Public read article attachments" ON storage.objects;
CREATE POLICY "Public read article attachments" ON storage.objects
  FOR SELECT USING (bucket_id = 'article-attachments');

DROP POLICY IF EXISTS "Engineers and admins can upload article attachments" ON storage.objects;
CREATE POLICY "Engineers and admins can upload article attachments" ON storage.objects
  FOR INSERT TO authenticated
  WITH CHECK (
    bucket_id = 'article-attachments'
    AND public.has_role(ARRAY['engineer', 'admin'])
  );

DROP POLICY IF EXISTS "Engineers and admins can update article attachments" ON storage.objects;
CREATE POLICY "Engineers and admins can update article attachments" ON storage.objects
  FOR UPDATE TO authenticated
  USING (
    bucket_id = 'article-attachments'
    AND public.has_role(ARRAY['engineer', 'admin'])
  )
  WITH CHECK (
    bucket_id = 'article-attachments'
    AND public.has_role(ARRAY['engineer', 'admin'])
  );

DROP POLICY IF EXISTS "Engineers and admins can delete article attachments" ON storage.objects;
CREATE POLICY "Engineers and admins can delete article attachments" ON storage.objects
  FOR DELETE TO authenticated
  USING (
    bucket_id = 'article-attachments'
    AND public.has_role(ARRAY['engineer', 'admin'])
  );

-- ---------- 3. Authors can delete their own articles ----------
DROP POLICY IF EXISTS "Authors can delete their articles" ON public.articles;
CREATE POLICY "Authors can delete their articles" ON public.articles
  FOR DELETE TO authenticated
  USING (author_id = auth.uid());

-- ---------- 4. Article comments ----------
ALTER TABLE public.comments
  ADD COLUMN IF NOT EXISTS article_id UUID REFERENCES public.articles(id) ON DELETE CASCADE;

ALTER TABLE public.comments ALTER COLUMN post_id DROP NOT NULL;

DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'comments_single_target'
      AND conrelid = 'public.comments'::regclass
  ) THEN
    ALTER TABLE public.comments
      ADD CONSTRAINT comments_single_target CHECK (
        (post_id IS NOT NULL AND article_id IS NULL) OR
        (post_id IS NULL AND article_id IS NOT NULL)
      );
  END IF;
END $$;

CREATE INDEX IF NOT EXISTS idx_comments_article ON public.comments(article_id);

-- ---------- 4b. Comment likes ----------
-- The `likes` table only supported posts and articles, so the existing
-- comment "like" button always failed. Add a nullable `comment_id` target.
ALTER TABLE public.likes
  ADD COLUMN IF NOT EXISTS comment_id UUID REFERENCES public.comments(id) ON DELETE CASCADE;

ALTER TABLE public.likes DROP CONSTRAINT IF EXISTS like_target;
ALTER TABLE public.likes
  ADD CONSTRAINT like_target CHECK (
    ((post_id IS NOT NULL)::int +
     (article_id IS NOT NULL)::int +
     (comment_id IS NOT NULL)::int) = 1
  );

CREATE UNIQUE INDEX IF NOT EXISTS one_like_per_user_per_comment
  ON public.likes(user_id, comment_id)
  WHERE comment_id IS NOT NULL;

CREATE INDEX IF NOT EXISTS idx_likes_comment ON public.likes(comment_id);

-- ---------- 5. Engineers + admins can manage chapters and lessons ----------
DROP POLICY IF EXISTS "Admins can manage chapters" ON public.chapters;
DROP POLICY IF EXISTS "Engineers and admins can manage chapters" ON public.chapters;
CREATE POLICY "Engineers and admins can manage chapters" ON public.chapters
  FOR ALL TO authenticated
  USING (public.has_role(ARRAY['engineer', 'admin']))
  WITH CHECK (public.has_role(ARRAY['engineer', 'admin']));

DROP POLICY IF EXISTS "Admins can manage lessons" ON public.lessons;
DROP POLICY IF EXISTS "Engineers and admins can manage lessons" ON public.lessons;
CREATE POLICY "Engineers and admins can manage lessons" ON public.lessons
  FOR ALL TO authenticated
  USING (public.has_role(ARRAY['engineer', 'admin']))
  WITH CHECK (public.has_role(ARRAY['engineer', 'admin']));

-- ---------- Verification ----------
-- 1) SELECT id, public, file_size_limit, allowed_mime_types
--      FROM storage.buckets WHERE id = 'article-attachments';
-- 2) SELECT column_name, is_nullable FROM information_schema.columns
--      WHERE table_name = 'comments' AND column_name IN ('post_id', 'article_id');
-- 3) As an engineer, create a chapter/lesson from the subject/chapter screens.
-- 4) As an engineer, publish an article with a PDF/PPTX/PNG attachment and
--      confirm other users can open it and comment on the article.
-- 5) Like a comment as a signed-in user and confirm it persists.
