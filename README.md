# Telecommunication Club

A responsive Flutter web app for a student-led telecom community. It gives learners one place to discover the full telecom curriculum, browse subjects by academic year/semester, and engage with the community.

## What is included

- **Home** — animated hero, member stats, featured subjects, learning paths, and join banner
- **Course Catalogue** — full academic hierarchy: Year 1-5 → Semester 1/2 → Subjects → Chapters → Lessons
- **Subject Detail** — outcomes, syllabus, chapters, lessons, professor info, and resources
- **Learning Dashboard** — interactive curriculum browser with progress tracking
- **Community** — posts, discussions, and peer interaction
- **Articles** — technical articles and tutorials
- **Resources** — file uploads and shared materials
- **Auth** — login, register, password reset with Supabase Auth
- **Admin Dashboard** — full CRUD for curriculum management (years, semesters, subjects, chapters, lessons)
- **Profile** — user profiles with roles (student, professor, admin)
- **404 page** and clean URL routing (`/courses`, `/learning`, `/year/...`, `/semester/...`, `/subject/...`, `/chapter/...`, `/lesson/...`, `/community`, `/articles`, `/resources`, `/profile`, `/admin`)

All curriculum data is stored in **Supabase PostgreSQL** and loaded dynamically — no hardcoded courses.

## Run it

```bash
flutter pub get
flutter run -d chrome        # or: flutter run -d web-server
```

For local development with Supabase:
```bash
flutter run -d chrome \
  --dart-define=SUPABASE_URL=https://your-project.supabase.co \
  --dart-define=SUPABASE_ANON_KEY=your-anon-key
```

Production build:

```bash
flutter build web --release
```

The build output is in `build/web`. Because the app uses path-based URLs, configure your host to serve `index.html` for unknown paths (an SPA rewrite).

## GitHub Pages Deployment

This repo includes a GitHub Actions workflow (`.github/workflows/deploy.yml`) that:
1. Builds the Flutter web app with `--base-href /telecommunication-club/`
2. Injects Supabase credentials via `--dart-define` from GitHub Secrets
3. Deploys to GitHub Pages

**Required GitHub Secrets:**
- `SUPABASE_URL` — your Supabase project URL
- `SUPABASE_ANON_KEY` — your Supabase anon/public key

Setup → Secrets and variables → Actions → New repository secret

> The `SUPABASE_ANON_KEY` is a public client key and will be visible in the compiled JavaScript. That is expected — security depends on the Row Level Security policies and migration `009`. **Never** add a `service_role` / secret key to this workflow or to `lib/config/supabase_config.dart`.

**Enable GitHub Pages:**
Settings → Pages → Build and deployment → Source: **GitHub Actions**

The site will be available at: `https://<your-username>.github.io/telecommunication-club/`

## Local backend and PostgreSQL (Docker)

Start the FastAPI backend and local PostgreSQL database:

```bash
docker compose up -d --build
```

- Backend API: http://localhost:8000 (health check: http://localhost:8000/health)
- PostgreSQL: host `localhost`, port `5435`, database `database`, username `postgres`, password `localdevpassword` (override with the `POSTGRES_PASSWORD` env var; the stack is bound to `127.0.0.1` only and is for local learning, not production)

The database schema and seed data are loaded from `postgresql/init.sql` on first volume creation.

Note: The Flutter web app reads/writes Supabase (`lib/config/supabase_config.dart`), not this local FastAPI/PostgreSQL stack.

## Project structure

```
lib/
├─ main.dart                     app shell, theme, scroll behaviour, providers
├─ router.dart                   URL parsing and page transitions
├─ theme.dart                    colours, typography, shadows, component themes
├─ config/
│  └─ supabase_config.dart       Supabase config (injected via --dart-define)
├─ models/
│  ├─ academic.dart              Year, Semester, Subject, Chapter, Lesson
│  ├─ community.dart             Post, Comment, Reaction
│  ├─ member.dart                Membership registration
│  ├─ resource.dart              Uploaded resources
│  └─ user_profile.dart          User profile with roles
├─ data/
│  ├─ courses.dart               (legacy) category/icon/color helpers
│  └─ site_data.dart             testimonials, FAQ, values, static content
├─ services/
│  ├─ academic_service.dart      Curriculum CRUD + hierarchy loading
│  ├─ auth_service.dart          Supabase Auth state management
│  ├─ community_service.dart     Posts, comments, reactions
│  ├─ membership_service.dart    Local membership storage
│  ├─ resource_service.dart      File uploads to Supabase Storage
│  └─ supabase_service.dart      Supabase client singleton
├─ utils/                        formatting, navigation, URL strategy
├─ widgets/                      shared UI (nav, footer, cards, chips, FAQ, reveal, scaffold)
└─ screens/
   ├─ home_screen.dart           composes home page sections
   ├─ home/                      one file per home section
   ├─ courses_screen.dart        catalogue with search + year/semester filters
   ├─ courses/                   header, filter bar
   ├─ academic/
   │  ├─ academic_year_screen.dart   Years 1-5 overview
   │  ├─ semester_screen.dart        Semesters in a year
   │  ├─ subject_detail_screen.dart  Subject with chapters/lessons
   │  └─ chapter_lesson_screen.dart  Chapter with lesson list + lesson detail
   ├─ community/                 posts feed, post detail, create post
   ├─ articles/                  articles list, detail, create
   ├─ profile/                   profile view + edit
   ├─ admin/
   │  └─ admin_dashboard_screen.dart Full curriculum CRUD UI
   ├─ login_screen.dart
   ├─ register_screen.dart
   ├─ reset_password_screen.dart
   ├─ signup_screen.dart
   ├─ resources_screen.dart
   └─ not_found_screen.dart
```

## Customising

- **Curriculum:** Manage via Admin Dashboard (`/admin`) or Supabase Table Editor
- **Static copy, FAQs, values:** edit `lib/data/site_data.dart`
- **Brand colours and type:** edit `lib/theme.dart`
- **Category icons/colors:** edit `lib/data/courses.dart`

## Database Schema

Run migrations in `supabase/migrations/` in order:
1. `001_initial_schema.sql` — core tables
2. `002_profile_trigger.sql` — profile auto-creation
3. `003_storage_buckets.sql` — file storage
4. `004_fix_rls_recursion.sql` — RLS policies
5. `005_grant_api_privileges.sql` — API grants
6. `006_subject_professor.sql` — professor field
7. `007_year3_curriculum.sql` — Year 3 seed data
8. `008_year5_semester1_curriculum.sql` — Year 5 Semester 1 seed data
9. `009_security_hardening.sql` — role-escalation trigger, notification/report policy fixes, anon write revoke, storage bucket limits

> `009` is required for a secure deployment: it stops signed-in users from promoting themselves to `admin` through the profiles REST endpoint.

## Testing

```bash
flutter analyze
flutter test
```

Widget tests cover the landing page and catalogue search.