# Supabase Management Guide — Telecom Club

A practical, project-specific guide for managing the online Supabase backend of the Telecom Club Flutter web app.

- **Project dashboard:** https://supabase.com/dashboard/project/ribupjmyruoklzahkoip
- **Project URL:** `https://ribupjmyruoklzahkoip.supabase.co`
- **Project ref:** `ribupjmyruoklzahkoip`
- **App config:** `lib/config/supabase_config.dart`
- **Related docs:** `supabase/SETUP_LOG.md` (migration log/runbook), `supabase/RECOVERY_AND_BACKUP.md` (recovery/backup)
- **Last reviewed:** 2026-12-22

> **Golden rules**
> 1. The Supabase Dashboard is the source of truth. The in-app `/admin` page is only a helper and has known unfinished parts (see section 7).
> 2. Never commit the `service_role` key, database passwords, or database dumps.
> 3. Never disable Row Level Security (RLS) to "make something work".
> 4. Schema/data structure changes must be recorded as a numbered migration in `supabase/migrations/` and logged in `SETUP_LOG.md`.
> 5. Real curriculum must stay editable from Supabase Table Editor without code changes.

---

## Table of contents

1. [Where to do what in the Dashboard](#1-where-to-do-what-in-the-dashboard)
2. [First: make yourself an admin](#2-first-make-yourself-an-admin)
3. [Managing users](#3-managing-users-watching-users)
4. [Managing curriculum](#4-managing-curriculum-years--semesters--subjects--chapters--lessons)
5. [Managing resources (PDF / slides)](#5-managing-resources-pdf--slides)
6. [Community, articles, and moderation](#6-community-articles-and-moderation)
7. [The `/admin` page: what works today](#7-the-admin-page-what-actually-works-today)
8. [Security rules](#8-security-rules-important)
9. [Backups and safe schema workflow](#9-backups-and-safe-workflow-for-schema-changes)
10. [Copy-paste daily checklist](#10-copy-paste-daily-checklist)
11. [Recommended next steps](#11-recommended-next-steps-for-your-project-right-now)
12. [Troubleshooting common problems](#12-troubleshooting-common-problems)

---

## 1. Where to do what in the Dashboard

| What you want to do | Dashboard location |
|---|---|
| Browse/edit rows like a spreadsheet | **Table Editor** |
| Run queries and bulk updates | **SQL Editor** |
| Upload/open PDFs and slides | **Storage** → bucket `resources` |
| Manage accounts, passwords, emails | **Authentication** → **Users** |
| Signup/email confirmation/redirect settings | **Authentication** → **Providers / URL Configuration** |
| Check app keys | **Project Settings** → **API** |
| Backups / restore | **Database** → **Backups** |
| Watch errors and API traffic | **Logs** |

### Quick schema map

| Area | Tables |
|---|---|
| People | `profiles` (linked to `auth.users`) |
| Curriculum | `academic_years` → `semesters` → `subjects` → `chapters` → `lessons` |
| Learning materials | `resources` + Storage bucket `resources` |
| Community | `posts`, `comments`, `likes`, `bookmarks`, `reports`, `notifications`, `lesson_progress` |
| Articles | `articles`, `ratings` + Storage bucket `article-covers` |
| Avatars | `profiles.avatar_url` + Storage bucket `avatars` |

Storage buckets:

| Bucket | Public read | Who can write |
|---|---|---|
| `avatars` | Yes | Each user in their own `<uid>/...` folder |
| `resources` | Yes | `engineer` and `admin` only |
| `article-covers` | Yes | `engineer` and `admin` only |
| `article-attachments` | Yes | `engineer` and `admin` only; MIME allowlist (no HTML/SVG/scripts) enforced by migration `012` |

---

## 2. First: make yourself an admin

The in-app upload buttons and `/admin` page require a profile role of `admin` or `engineer`. New accounts default to `student`.

Run this in **SQL Editor** (after the account has signed up at least once):

```sql
UPDATE public.profiles
SET role = 'admin'
WHERE email = 'phoeurnsithuon@gmail.com'
RETURNING id, email, role;
```

Then refresh the app, or log out and log in again, so the new role is loaded.

### Roles

| Role | Meaning | Can do |
|---|---|---|
| `student` | Normal learner | Read, post, comment, report, manage own profile/avatar, bookmark, track progress |
| `engineer` | Trusted contributor / lecturer | Everything a student can do, plus upload resources and article covers, create articles |
| `admin` | Full manager | Everything, plus manage profiles, curriculum, all resources, moderation, reports |

Promote to engineer:

```sql
UPDATE public.profiles SET role = 'engineer' WHERE email = 'person@gmail.com';
```

Demote back to student:

```sql
UPDATE public.profiles SET role = 'student' WHERE email = 'someone@gmail.com';
```

> Record role setup in `supabase/SETUP_LOG.md` step 6.

---

## 3. Managing users ("watching users")

### Where users live

Two linked places:

1. **Authentication → Users** — login account (email, password, confirmation, reset). Do not insert rows manually here.
2. **Table Editor → `profiles`** — public profile (role, full name, academic year, avatar, etc.).

When someone signs up, trigger `on_auth_user_created` automatically creates their `profiles` row.

### See all users

SQL Editor:

```sql
SELECT id, email, username, full_name, role, academic_year, created_at
FROM public.profiles
ORDER BY created_at DESC;
```

Or Table Editor → `profiles`.

### Find one user

```sql
SELECT id, email, username, full_name, role, created_at
FROM public.profiles
WHERE email ILIKE '%sithuon%';
```

### Change someone's role

Option A — SQL:

```sql
UPDATE public.profiles
SET role = 'engineer'
WHERE email = 'person@gmail.com';
```

Option B — `/admin` → **Users** tab → **Change Role** (works when logged in as admin).

### Password reset / email confirmation

Go to **Authentication → Users**, click the user, then:

- **Send password recovery** — sends a password reset email.
- Resend confirmation if the account was never confirmed.
- If login emails do not arrive: check **Authentication → Providers → Email** settings and email templates.

Also check **Authentication → URL Configuration**: for Flutter web, add your deployed URL and local dev URL (e.g. `http://localhost:xxxx`) to the redirect URLs, otherwise confirmation/reset links may redirect to the wrong page.

### Delete a user account

Preferred way: **Authentication → Users** → user menu → **Delete user**.

This cascades through `profiles` and removes the user's posts, comments, articles, resources rows, ratings, bookmarks, reports, notifications, and progress.

**Storage files are not deleted automatically.** Before deleting, list their uploads:

```sql
SELECT id, title, file_path
FROM public.resources
WHERE uploaded_by = (SELECT id FROM public.profiles WHERE email = 'person@gmail.com');
```

Then remove those files from Storage if you want to reclaim space.

### Banning users

There is no `is_banned` column in the schema. The **Ban** and **Delete** buttons in `/admin` are currently placeholder UI that do nothing.

Practical options:

- Stop them publishing: demote to `student` (no resource/article uploads).
- Block login: disable/remove the account from **Authentication → Users**.
- A real in-app ban feature would require a new migration adding a flag and RLS checks — it does not exist today.

### Watch new signups

```sql
SELECT email, username, role, created_at
FROM public.profiles
ORDER BY created_at DESC
LIMIT 20;
```

---

## 4. Managing curriculum (years → semesters → subjects → chapters → lessons)

Structure:

```text
academic_years (Year 1 … Year 5)
└── semesters (Semester 1, Semester 2)
    └── subjects (code, title, professor_name, description, …)
        └── chapters (chapter_number, title, …)
            └── lessons (lesson_number, title, content, videos, …)
```

All of this is editable from **Table Editor** without code changes.

### Common fields

| Table | Useful fields |
|---|---|
| `academic_years` | `year_number` (1–5), `title`, `description`, `is_active`, `display_order` |
| `semesters` | `academic_year_id`, `semester_number` (1/2), `title`, `description`, `is_active`, `display_order` |
| `subjects` | `semester_id`, `code`, `title`, `description`, `professor_name`, `learning_objectives`, `icon`, `image_url`, `is_active`, `display_order` |
| `chapters` | `subject_id`, `chapter_number`, `title`, `description`, `learning_objectives`, `is_active`, `display_order` |
| `lessons` | `chapter_id`, `lesson_number`, `title`, `introduction`, `content`, `images`, `equations`, `code_examples`, `video_urls`, `practice_exercises`, `estimated_duration_minutes`, `is_active`, `display_order` |

- `is_active = false` hides a row from the public site. Prefer this over deleting when temporarily removing content.
- `display_order` controls ordering (lower first).
- `learning_objectives`, `images`, `equations`, `code_examples`, `video_urls` are arrays; editing arrays in SQL is safer than in Table Editor.

### View the whole curriculum

```sql
SELECT
  ay.year_number,
  s.semester_number,
  s.title AS semester,
  sub.code,
  sub.title AS subject,
  sub.professor_name,
  sub.is_active,
  sub.display_order
FROM public.subjects sub
JOIN public.semesters s ON s.id = sub.semester_id
JOIN public.academic_years ay ON ay.id = s.academic_year_id
ORDER BY ay.year_number, s.semester_number, sub.display_order, sub.title;
```

### Edit a subject (professor name, code, description, order)

Table Editor → `subjects` → edit cell → save. Or SQL:

```sql
UPDATE public.subjects
SET professor_name = 'Dr. Sok Dara',
    code = 'TC302',
    display_order = 2
WHERE title = 'Introduction to Computer Networks';
```

### Add a new subject

```sql
INSERT INTO public.subjects
  (semester_id, code, title, description, professor_name,
   is_active, display_order)
SELECT
  s.id,
  'TC301',
  'Signals and Systems',
  'Course description here.',
  'Dr. Example',
  true,
  10
FROM public.semesters s
JOIN public.academic_years ay ON ay.id = s.academic_year_id
WHERE ay.year_number = 3 AND s.semester_number = 2;
```

### Activate a semester

Example — Year 3 Semester 1 when its subjects are ready:

```sql
UPDATE public.semesters s
SET is_active = true,
    description = 'Year 3 Semester 1 subjects'
FROM public.academic_years ay
WHERE s.academic_year_id = ay.id
  AND ay.year_number = 3
  AND s.semester_number = 1;
```

### Check and fix duplicate subjects

“Discrete Mathematics” currently appears in two semesters. Find them:

```sql
SELECT sub.title, ay.year_number, s.semester_number, sub.id
FROM public.subjects sub
JOIN public.semesters s ON s.id = sub.semester_id
JOIN public.academic_years ay ON ay.id = s.academic_year_id
WHERE sub.title = 'Discrete Mathematics';
```

Generic duplicate check:

```sql
SELECT title, count(*)
FROM public.subjects
GROUP BY title
HAVING count(*) > 1;
```

If Discrete Mathematics belongs to Year 3 Semester 1, move only the Semester 2 copy:

```sql
UPDATE public.subjects
SET semester_id = (
  SELECT s.id
  FROM public.semesters s
  JOIN public.academic_years ay ON ay.id = s.academic_year_id
  WHERE ay.year_number = 3 AND s.semester_number = 1
)
WHERE title = 'Discrete Mathematics'
  AND semester_id = (
    SELECT s.id
    FROM public.semesters s
    JOIN public.academic_years ay ON ay.id = s.academic_year_id
    WHERE ay.year_number = 3 AND s.semester_number = 2
  );
```

If duplicates are in the same semester, keep one row and delete extras only after checking they have no chapters/resources attached.

### Add a chapter and a lesson

```sql
-- Add a chapter under a subject
INSERT INTO public.chapters
  (subject_id, chapter_number, title, description, is_active, display_order)
SELECT id, 1, 'Introduction', 'Chapter overview', true, 1
FROM public.subjects
WHERE title = 'Introduction to Computer Networks';

-- Add a lesson under that chapter
INSERT INTO public.lessons
  (chapter_id, lesson_number, title, introduction, content,
   is_active, display_order)
SELECT c.id, 1, 'What is a computer network?',
       'Short introduction',
       'Markdown lesson content goes here.',
       true, 1
FROM public.chapters c
JOIN public.subjects sub ON sub.id = c.subject_id
WHERE sub.title = 'Introduction to Computer Networks'
  AND c.chapter_number = 1;
```

> `chapters` and `lessons` are currently empty online; they will appear once added.

### Restructuring warning

Deleting a subject cascades to its semesters' chapters/lessons (via `ON DELETE CASCADE`), and deleting a chapter cascades its lessons and sets `resources.chapter_id` to `NULL`. Prefer `is_active = false` when unsure, and check `resources` before deleting curriculum.

---

## 5. Managing resources (PDF / slides)

### How the app shows a resource

A resource exists in **two places**:

1. The file in **Storage → bucket `resources`**
2. A row in **Table Editor → `resources`**

The public site shows a resource only when all of these are true:

- `is_approved = true`
- `is_active = true`
- linked to a `subject_id` and/or `chapter_id` matching the page being viewed

`lesson_id` is stored and queried, but lesson pages do not display resource lists yet — link to `subject_id` or `chapter_id` for now.

### `resources` columns

| Column | Notes |
|---|---|
| `id` | UUID, auto |
| `subject_id`, `chapter_id`, `lesson_id` | FK links; at least one of subject/chapter should be set for display |
| `uploaded_by` | Required, must be an existing `profiles.id` |
| `title` | Required |
| `description` | Optional |
| `resource_type` | Required enum (see below) |
| `file_path` | Required, path of the file **inside** the `resources` bucket (not a full URL) |
| `file_size`, `mime_type` | Optional metadata |
| `download_count` | Default 0 |
| `is_approved`, `is_active` | Default false / true |
| `tags` | Optional text array |

`resource_type` enum values:
`pdf`, `lecture_notes`, `presentation`, `image`, `diagram`, `video`, `exercise`, `solution`, `code_example`, `project_document`.

### Method A — In-app upload (easiest)

1. Promote your account to `admin` or `engineer` (section 2).
2. Refresh/re-login.
3. Open the app → go to a subject page or chapter page.
4. Click **Upload slides / PDF**.
5. Enter title, resource type, description, choose the file, upload.

Behind the scenes:

- File uploads to Storage bucket `resources` with a folder path tied to the subject/chapter.
- A `resources` row is inserted and linked automatically.
- `is_approved` is set to `true` automatically, so it appears immediately.

Allowed file types by resource type (common cases):

| Resource type | Allowed extensions |
|---|---|
| `pdf` | `pdf` |
| `lecture_notes` | `pdf`, `doc`, `docx`, `txt` |
| `presentation` | `ppt`, `pptx`, `pdf` |
| `image` / `diagram` | image formats |
| `exercise` | `pdf`, `doc`, `docx`, `txt`, `zip` |
| `solution` | `pdf`, `doc`, `docx`, `zip`, `rar` |
| `code_example` | code files / archives |
| `project_document` | documents |

### Method B — Manual upload from the Dashboard

Use this for bulk uploads or when the in-app button is unavailable.

**Step 1 — Upload the file**

Go to **Storage → `resources`** → upload. Folders like `year3/intro-networks/` are fine. Note the object **path**, e.g. `year3/intro-networks/ch1.pdf` — not the full URL.

**Step 2 — Insert the database row**

Table Editor → `resources` → **Insert row**, or SQL:

```sql
INSERT INTO public.resources
  (subject_id, chapter_id, lesson_id, uploaded_by,
   title, description, resource_type, file_path,
   mime_type, file_size, is_approved, is_active)
VALUES (
  (SELECT id FROM public.subjects
   WHERE title = 'Introduction to Computer Networks'
   ORDER BY created_at LIMIT 1),
  NULL,
  NULL,
  (SELECT id FROM public.profiles WHERE email = 'phoeurnsithuon@gmail.com'),
  'Chapter 1 slides',
  'Introductory slides for Chapter 1',
  'presentation',
  'year3/intro-networks/ch1.pdf',
  'application/pdf',
  1234567,
  true,
  true
);
```

Checklist:

- `file_path` must be the exact object path inside the bucket, not `https://...`.
- `uploaded_by` must be an existing `profiles.id`.
- `resource_type` must be a valid enum value.
- `is_approved = true` and `is_active = true` for it to appear.
- Manual Storage uploads from the Dashboard bypass Storage RLS (Dashboard runs as service role), so you can upload even if your app role is `student`; the database row is still required.

### Approve / hide / edit / delete

**Approve a manual upload:**

```sql
UPDATE public.resources
SET is_approved = true
WHERE id = 'paste-resource-uuid';
```

**Hide without deleting (soft remove):**

```sql
UPDATE public.resources
SET is_active = false
WHERE id = 'paste-resource-uuid';
```

**Edit title/description/type/link:** Table Editor → `resources` → edit, or SQL update.

**Delete permanently:**

1. Table Editor → `resources` → delete the row.
2. Storage → `resources` → delete the actual file.

Deleting the row does **not** delete the file; deleting the file while the row exists leaves a broken link.

### Resource warnings

- **`/admin` Resources tab is broken** — it queries `status`, `reviewed_by`, `reviewed_at` columns that do not exist on `resources`. Use Table Editor or SQL instead.
- `resources` bucket is public-read, so anyone with the exact file URL can open a file even before its row is approved. Keep sensitive/unpublished files out of the bucket.
- Engineers can upload and edit their own rows; deleting other people's rows is safest as admin or via SQL Editor.
- Deleting a subject/chapter sets resource FKs to `NULL` (resources are not deleted, just orphaned and hidden from pages). Re-link or remove them.

---

## 6. Community, articles, and moderation

| Table | Purpose | Admin fields |
|---|---|---|
| `posts` | Community posts | `is_published`, `is_pinned`, `category`, `images`, `attachments`, `view_count` |
| `comments` | Replies on posts | delete inappropriate rows (`parent_id` for threaded replies) |
| `articles` | Blog/articles | `is_published`, `published_at`, `slug`, `cover_image_url`, `category`, `reading_time_minutes` |
| `reports` | User reports | `status` (`pending`/`reviewed`/`resolved`/`dismissed`), `admin_notes`, `reviewed_by`, `reviewed_at` |
| `likes` | Post/article likes | one per user per item |
| `ratings` | 1–5 article ratings | `rating`, `review` |
| `bookmarks` | User saved items | private to user |
| `notifications` | Per-user notifications | `is_read` |
| `lesson_progress` | Per-user lesson progress | `completed`, `progress_percentage`, `completed_at` |

### Posts

```sql
-- Hide a post without deleting
UPDATE public.posts SET is_published = false WHERE id = 'post-uuid';

-- Pin/unpin
UPDATE public.posts SET is_pinned = true WHERE id = 'post-uuid';

-- Delete a post (comments cascade)
DELETE FROM public.posts WHERE id = 'post-uuid';
```

List recent posts:

```sql
SELECT p.id, p.title, p.category, p.is_published, p.is_pinned,
       p.created_at, u.email AS author
FROM public.posts p
JOIN public.profiles u ON u.id = p.author_id
ORDER BY p.created_at DESC
LIMIT 50;
```

### Comments

```sql
SELECT c.id, c.post_id, c.content, c.created_at, u.email AS author
FROM public.comments c
JOIN public.profiles u ON u.id = c.author_id
ORDER BY c.created_at DESC
LIMIT 50;

DELETE FROM public.comments WHERE id = 'comment-uuid';
```

### Articles

1. Upload cover image to **Storage → `article-covers`** and set `cover_image_url` as the app expects.
2. Create/edit the row in `articles`; `slug` must be unique.
3. Keep `is_published = false` while drafting.
4. When ready:

```sql
UPDATE public.articles
SET is_published = true,
    published_at = NOW()
WHERE slug = 'my-article-slug'
RETURNING id, title, slug, is_published, published_at;
```

### Reports

The `/admin` → **Reports** tab works. SQL equivalent:

```sql
-- Pending reports
SELECT r.id, r.reason, r.post_id, r.comment_id, r.article_id,
       r.created_at, p.email AS reporter_email
FROM public.reports r
JOIN public.profiles p ON p.id = r.reporter_id
WHERE r.status = 'pending'
ORDER BY r.created_at DESC;

-- Resolve a report
UPDATE public.reports
SET status = 'resolved',
    admin_notes = 'Removed the offending comment',
    reviewed_by = (SELECT id FROM public.profiles WHERE email = 'phoeurnsithuon@gmail.com'),
    reviewed_at = NOW()
WHERE id = 'report-uuid';
```

Statuses: `pending`, `reviewed`, `resolved`, `dismissed`.

### Learning activity

`lesson_progress` is private to each user in the app, but inspectable in SQL Editor:

```sql
SELECT p.email, lp.lesson_id, lp.completed, lp.progress_percentage, lp.completed_at
FROM public.lesson_progress lp
JOIN public.profiles p ON p.id = lp.user_id
ORDER BY lp.completed_at DESC NULLS LAST
LIMIT 100;
```

---

## 7. The `/admin` page: what actually works today

| Area | Status |
|---|---|
| Access check | Works; requires profile role `admin` |
| Dashboard stats | Mostly works, but pending-resources stat queries a missing column |
| Users tab | Lists users; **Change Role works**; **Ban** and **Delete** are empty placeholders |
| Academic tab | Academic years CRUD works |
| Reports tab | Works (resolve/dismiss) |
| Resources tab | **Broken** — queries non-existent `status`/`reviewed_by`/`reviewed_at` columns. Use Table Editor or SQL. |

Until fixed in code, rely on the Supabase Dashboard.

---

## 8. Security rules (important)

### Keys

- `lib/config/supabase_config.dart` contains the **publishable/anon key**. It is designed to be public in a web client and is safe as long as RLS stays enabled.
- **Never put the `service_role` key or database password in Flutter code, migrations, screenshots, chat, or Git.** If leaked, rotate it in Project Settings → API.
- Never disable RLS. Never grant broad policies "for testing" on the production project.

### What RLS currently enforces

- Curriculum: public sees only `is_active = true`; only admins can manage.
- Resources: public sees only `is_approved = true AND is_active = true`; engineers/admins can insert; admins manage all; uploaders can update their own.
- Storage: `avatars` public-read + own-folder writes; `resources` and `article-covers` public-read + engineer/admin writes.
- Posts/comments: users create their own; admins moderate/delete.
- Articles: engineers/admins create; authors update own; admins manage all; public sees `is_published = true`.
- Reports: users see/create their own; admins view/resolve all.
- Notifications and progress: user-private.

### Hardening already added (keep these applied)

- **`009_security_hardening.sql`** — trigger blocks non-admins from changing their own `role`/`email`/`id`; post authors cannot pin posts on update; notification inserts removed; anon write grants revoked; avatars/covers/resources buckets have size and MIME limits.
- **`010_hide_profile_emails.sql`** — `profiles.email` is no longer readable through the public REST API; admins read emails only through `admin_list_profiles()`.
- **`012_security_hardening.sql`** — `article-attachments` bucket restricted to safe document/image/media/archive MIME types (no HTML/SVG/generic binary); post inserts cannot set `is_pinned` or `view_count`; article/resource inserts must use the caller's own user id; anon cannot execute `admin_list_profiles()` and future public functions do not default to anon EXECUTE.

If any of these are not applied yet, run them in the SQL Editor in order and record the date in `SETUP_LOG.md`.

Also:
- **Email confirmation is OFF** for low-friction signup: **Authentication → Sign In / Providers → Email → Confirm email** disabled. New users are signed in immediately after registering. Trade-off: anyone can register with an email they do not own, so keep CAPTCHA/rate limits enabled and moderate spam accounts.
  - If you turn **Confirm email ON**, the user must open the link in the **same browser** they signed up in (the app uses Supabase PKCE), and `Site URL` / `Redirect URLs` must include `https://thuon09.github.io/telecommunication-club/**` and your local dev URL. Opening the link on a phone will fail with PKCE. To support cross-device links, either keep confirmation OFF or use a custom email template with `token_hash` + `verifyOtp`.
- Use strong passwords for admin accounts and keep the number of `admin` accounts small.
- Public buckets are readable by anyone (and enumerable via the Storage list API). Never upload sensitive or draft material there; keep unpublished files local until ready to publish.

---

## 9. Backups and safe workflow for schema changes

### Backups

- Check **Database → Backups** for your plan's backup/restore options.
- Free plan: take periodic manual exports — Table Editor CSV export, or `pg_dump` with the connection string from Project Settings → Database.
- Store dumps outside the repo; never commit dumps or connection strings.
- See also `supabase/RECOVERY_AND_BACKUP.md`.
- Test a restore occasionally.

### Changing schema the right way

1. Create a new numbered file in `supabase/migrations/`, e.g. `008_protect_profile_role.sql`.
2. Run it in **SQL Editor**.
3. Run a verification query; record date/result/evidence in `supabase/SETUP_LOG.md`.
4. Mirror relevant changes to `001_initial_schema.sql` into `postgresql/init.sql`.
5. Commit migration + updated log together.

Do not edit already-applied migrations in place. Do not make manual dashboard schema changes that have no SQL file. (Editing rows in Table Editor is normal data management; changing columns/tables/policies should go through migrations.)

> Note: `SETUP_LOG.md` currently still lists migrations as “Not applied” even though the online DB has them. Update it with real applied dates/evidence.

Local Docker learning stack reset after changing `001`/`init.sql`:

```powershell
docker compose down -v
docker compose up -d --build
```

Local stack is practice only; production is Supabase Cloud.

---

## 10. Copy-paste daily checklist

**New signups**

```sql
SELECT email, username, role, created_at
FROM public.profiles
ORDER BY created_at DESC
LIMIT 20;
```

**Pending reports**

```sql
SELECT id, reason, post_id, comment_id, article_id, created_at
FROM public.reports
WHERE status = 'pending'
ORDER BY created_at DESC;
```

**All resources**

```sql
SELECT id, title, resource_type, subject_id, chapter_id,
       is_approved, is_active, created_at
FROM public.resources
ORDER BY created_at DESC;
```

**Approve pending resources**

```sql
UPDATE public.resources
SET is_approved = true
WHERE is_approved = false AND is_active = true
RETURNING id, title;
```

**Hide a bad resource**

```sql
UPDATE public.resources
SET is_active = false
WHERE id = 'resource-uuid';
```

**Counts overview**

```sql
SELECT
  (SELECT count(*) FROM public.academic_years) AS years,
  (SELECT count(*) FROM public.semesters) AS semesters,
  (SELECT count(*) FROM public.subjects) AS subjects,
  (SELECT count(*) FROM public.chapters) AS chapters,
  (SELECT count(*) FROM public.lessons) AS lessons,
  (SELECT count(*) FROM public.resources) AS resources;
```

---

## 11. Recommended next steps for your project right now

1. Promote `phoeurnsithuon@gmail.com` to `admin` (section 2), then refresh the app.
2. Add the role-protection migration (`008_protect_profile_role.sql`, section 8).
3. Confirm where “Discrete Mathematics” belongs and remove/move the duplicate.
4. Add chapters and lessons for subjects — those tables are currently empty.
5. Upload the first PDF/slides from the subject/chapter page to verify the upload flow end to end.
6. Update `supabase/SETUP_LOG.md` with actual applied migration status.
7. When uploading manually, keep the Storage object path and `resources.file_path` exactly in sync.

---

## 12. Troubleshooting common problems

| Problem | Likely cause | Fix |
|---|---|---|
| Upload button not visible in app | Your profile role is `student`, or role changed after login | Promote to `engineer`/`admin`, then refresh/re-login |
| “Admin Access Required” on `/admin` | Profile role is not `admin` | Run the admin SQL and re-login |
| Resource uploaded but not shown on page | `is_approved` false, `is_active` false, or not linked to that subject/chapter | Check row; approve; set `subject_id`/`chapter_id`; remember lesson pages don't list resources yet |
| Resource link opens 404 / broken | `file_path` does not match Storage object path, or object deleted | Check Storage path and update `file_path` |
| `new row violates row-level security policy` when inserting resource via app/API | Not engineer/admin, or `uploaded_by` not your profile id | Use engineer/admin account; ensure `uploaded_by` matches |
| Storage upload denied | Role not engineer/admin (for resources/covers) or avatar not in own `<uid>/` folder | Change role or upload from Dashboard Storage |
| Login/signup broken after new account | Profile row not created | Check trigger `on_auth_user_created` and `profiles` row; run `002_profile_trigger.sql` if missing |
| Permission denied for table `profiles` (42501) | API grants missing | Ensure `005_grant_api_privileges.sql` is applied |
| Infinite recursion in policy for `profiles` | Old recursive RLS policies | Ensure `004_fix_rls_recursion.sql` is applied |
| Admin Resources tab errors / shows nothing | Code queries non-existent columns | Manage resources via Table Editor/SQL until code fixed |
| Admin Ban/Delete does nothing | Buttons are placeholders | Delete user from Authentication → Users or demote role |
| Confirmation/reset email redirects wrong or 404 on another device | Site URL / Redirect URLs mismatch, or PKCE link opened in a different browser; deployed path is `/telecommunication-club/` | Set Site URL to `https://thuon09.github.io/telecommunication-club/`, add `https://thuon09.github.io/telecommunication-club/**` + local dev URL in Authentication → URL Configuration. For signup, the simplest fix is Confirm email OFF; PKCE links must be opened in the same browser that requested them |
| Subject/year missing on site | `is_active = false` or semester inactive | Set `is_active = true` on the row and its parent semester/year |
| Changes don't appear after edit | App cache / stale page | Refresh browser, or re-login if role changed |

---

*End of guide. Keep this file updated whenever the schema, policies, or admin features change.*
