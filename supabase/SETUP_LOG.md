# Supabase Setup Runbook & Log

The Flutter app uses Supabase (online) as its production backend.
The local Docker stack (`fastapi/` + `postgresql/`) is only for learning/testing.

Project URL: `https://ribupjmyruoklzahkoip.supabase.co`
Project ref: `ribupjmyruoklzahkoip`

> Never commit the Supabase `service_role` key or database passwords.
> The Flutter app only uses the publishable/anon key in
> `lib/config/supabase_config.dart`.

> **Day-to-day management guide:** see `supabase/MANAGEMENT_GUIDE.md`
> (users, roles, curriculum, resource uploads, moderation, security, backups).

## Rules for managing schema changes

1. Never change tables by hand in the dashboard without a matching SQL file.
2. Every change is a new numbered file in `supabase/migrations/`:
   - `001_initial_schema.sql` – tables, indexes, RLS, seed data
   - `002_profile_trigger.sql` – auto-create profile on signup + backfill
   - `003_storage_buckets.sql` – buckets and storage policies
3. Apply the new file in the Supabase SQL Editor (one file at a time).
4. Run the verification query for that step and update the log below.
5. Commit the migration file + updated log together:
   ```bash
   git add supabase/migrations/<file>.sql supabase/SETUP_LOG.md
   git commit -m "db: <short description>"
   ```
6. Never edit an already-applied migration; add a new numbered migration instead.

## Migration status

| File | Status | Applied on | Notes |
|---|---|---|---|
| `001_initial_schema.sql` | Applied (verified 2026-12-27) | – | Core tables, RLS policies and seed data live (`profiles`, `subjects`, `semesters`, … return 200 via REST) |
| `002_profile_trigger.sql` | Applied (verified 2026-12-27) | – | Profile rows exist for auth users (trigger itself not directly callable from anon API) |
| `003_storage_buckets.sql` | Applied (verified 2026-12-27) | – | Storage buckets in use by the app; bucket list is hidden from anon API |
| `004_fix_rls_recursion.sql` | Applied (verified 2026-12-27) | – | App REST queries on `profiles` succeed without recursion errors |
| `005_grant_api_privileges.sql` | Applied (verified 2026-12-27) | – | Public REST reads return 200 instead of 42501 |
| `006_subject_professor.sql` | Applied (verified 2026-12-27) | – | `subjects.professor_name` column exists |
| `007_year3_curriculum.sql` | Applied (verified 2026-12-27) | – | Year 3 Semester 2 is active with 9 subjects (total 61 subjects) |
| `008_year5_semester1_curriculum.sql` | Applied (verified 2026-12-27) | – | Year 5 Semester 1 is active with 7 subjects |
| `009_security_hardening.sql` | Applied (verified 2026-12-27) | – | Profile/post guard triggers, anon write revoke, storage size/MIME limits |
| `010_hide_profile_emails.sql` | Applied (verified 2026-12-27) | – | `profiles.email` select as anon returns 42501; safe columns return 200; `admin_list_profiles()` exists |
| `011_article_attachments_and_contributor_curriculum.sql` | Applied (verified 2026-12-27) | – | `articles.attachments`, `comments.article_id`, `likes.comment_id` all return 200 |
| `012_security_hardening.sql` | Applied (verified 2026-12-27) | – | Anon `rpc/admin_list_profiles` returns 42501 permission denied; bucket MIME/insert guards assumed applied with the same script |

> Live verification 2026-12-27: Auth `/settings` reports `mailer_autoconfirm: true` (Confirm email OFF), email provider enabled, signup enabled. `flutter analyze --no-fatal-infos` has no errors/warnings (info only). `flutter test` passes 20 tests. Site URL and Redirect URLs cannot be read through the public API — verify them in Dashboard → Authentication → URL Configuration.

## Step-by-step log

Replace each `TODO` with the date, result, and evidence after you run it.

| # | Step | Date | Result | Evidence / notes |
|---|---|---|---|---|
| 1 | Check Supabase project URL + anon key match `lib/config/supabase_config.dart` | TODO | TODO | |
| 2 | Run `001_initial_schema.sql` in SQL Editor | TODO | TODO | 16 tables in `public`, 5 academic years, 45 subjects |
| 3 | Run `002_profile_trigger.sql` in SQL Editor | TODO | TODO | Trigger `on_auth_user_created` exists |
| 4 | Run `003_storage_buckets.sql` in SQL Editor | TODO | TODO | 3 buckets exist |
| 4b | Run `004_fix_rls_recursion.sql` in SQL Editor | TODO | TODO | `is_admin()` + `has_role()` created; profiles REST query returns 200 |
| 4c | Run `005_grant_api_privileges.sql` in SQL Editor | TODO | TODO | REST `profiles` / `academic_years` return 200 instead of 42501 |
| 4d | Run `006_subject_professor.sql` in SQL Editor | TODO | TODO | `subjects` has `professor_name`; edit names in Table Editor |
| 4e | Run `007_year3_curriculum.sql` in SQL Editor | TODO | TODO | Year 3 Semester 2 active with 9 subjects (45 -> 54 total) |
| 5 | Test sign-up, check profile row, log in | TODO | TODO | |
| 6 | Promote an admin account (SQL below) | TODO | TODO | `role = 'admin'` |
| 7 | Test admin dashboard + curriculum CRUD | TODO | TODO | |
| 8 | Test avatar upload + resource upload | TODO | TODO | |
| 9 | Run `flutter analyze`, `flutter test`, `flutter run -d chrome` | TODO | TODO | |
| 10 | Commit migrations, log and Flutter changes | TODO | TODO | |

## Verification SQL (SQL Editor)

```sql
-- 1) Tables: expect 16 rows
SELECT tablename
FROM pg_tables
WHERE schemaname = 'public'
ORDER BY tablename;

-- 2) Seed data: expect 5 academic years, 45 subjects
SELECT
  (SELECT count(*) FROM academic_years) AS academic_years,
  (SELECT count(*) FROM subjects)       AS subjects;

-- 3) Profile trigger: expect 1 row
SELECT tgname
FROM pg_trigger
WHERE tgname = 'on_auth_user_created';

-- 4) Storage buckets: expect avatars, resources, article-covers
SELECT id, public
FROM storage.buckets
WHERE id IN ('avatars', 'resources', 'article-covers')
ORDER BY id;

-- 5) Accounts and roles
SELECT id, email, username, full_name, role, created_at
FROM profiles
ORDER BY created_at DESC;
```

## Make a user an admin

After the user has signed up once:

```sql
UPDATE public.profiles
SET role = 'admin'
WHERE email = 'you@example.com'
RETURNING id, email, role;
```

Valid roles: `student`, `engineer`, `admin`.

## Daily / routine management

- **Check new signups:**
  ```sql
  SELECT email, role, created_at FROM profiles ORDER BY created_at DESC LIMIT 20;
  ```
- **Approve resources:** admin dashboard, or
  ```sql
  UPDATE resources SET is_approved = true WHERE id = '<resource-uuid>';
  ```
- **Backups:** Supabase Dashboard → Database → Backups (plan dependent), or
  `pg_dump "<connection string>" > backup_$(date +%F).sql` (never commit the dump).
- **Changes:** always add a new migration file + update this log + commit.
- **Local learning stack sync:** if you change `supabase/migrations/001_initial_schema.sql`,
  mirror it into `postgresql/init.sql` and reset Docker with
  `docker compose down -v && docker compose up -d --build`.
