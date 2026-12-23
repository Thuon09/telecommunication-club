# Telecommunication Club

A responsive Flutter web app for a student-led telecom community. It gives learners one place to
discover telecom courses, compare tracks and sign up to join the club.

## What is included

- **Home** — animated hero, member stats, domain browser, featured courses, community proof,
  learning paths and a join banner.
- **Course catalogue** — full-text search plus domain and level filters, with empty states.
- **Course detail** — outcomes, syllabus, audience, prerequisites, instructor, enrolment card and
  related courses.
- **Join** — validated membership form with interest pre-selection, duplicate-email handling and a
  membership confirmation state.
- **About** — mission, values, club timeline, mentors and FAQ.
- **404 page** and clean URL routing (`/courses`, `/course/5g-nr-fundamentals`, `/join`, `/about`).

Memberships are stored locally in the browser with `shared_preferences`, so the prototype works
without a backend. Swapping in a real API only requires changing
`lib/services/membership_service.dart`.

## Run it

```bash
flutter pub get
flutter run -d chrome        # or: flutter run -d web-server
```

Production build:

```bash
flutter build web --release
```

The build output is in `build/web`. Because the app uses path-based URLs, configure your host to
serve `index.html` for unknown paths (an SPA rewrite).

## Local backend and PostgreSQL (Docker)

Start the FastAPI backend and local PostgreSQL database:

```bash
docker compose up -d --build
```

- Backend API: http://localhost:8000 (health check with database: http://localhost:8000/health)
- PostgreSQL (from your host / pgAdmin): host `localhost`, port `5435`, database `database`,
  username `postgres`, password `password`.
- Inside Docker the backend reaches PostgreSQL at host `postgresql`, port `5432` (set in
  `docker-compose.yml`).

The database schema and seed data are loaded from `postgresql/init.sql` the first time the
PostgreSQL container's volume is created. If you change that file, recreate the volume:

```bash
docker compose down -v
docker compose up -d --build
```

To run the backend outside Docker (for example `uvicorn main:app --reload` from the `fastapi/`
folder), install `requirements.txt` and keep PostgreSQL running in Docker. `fastapi/db.py`
defaults to `localhost:5435` so it connects to the published container port.

Note: the Flutter web app in `lib/` currently reads/writes Supabase (`lib/config/supabase_config.dart`),
not this local FastAPI/PostgreSQL stack.

## Project structure

```text
lib/
├─ main.dart                     app shell, theme and scroll behaviour
├─ router.dart                   URL parsing and page transitions
├─ theme.dart                    colours, typography, shadows and component themes
├─ models/                       Course, Member and registration result models
├─ data/
│  ├─ courses.dart               12-course catalogue + category helpers
│  └─ site_data.dart             testimonials, FAQ, team, values, timeline
├─ services/
│  └─ membership_service.dart    local membership storage (backend seam)
├─ utils/                        formatting, navigation, URL strategy
├─ widgets/                      shared UI (nav, footer, cards, chips, FAQ, reveal)
└─ screens/
   ├─ home_screen.dart           composes the home bands
   ├─ home/                      one file per home section
   ├─ courses_screen.dart        catalogue state (search + filters)
   ├─ courses/                   header, filter bar, grid
   ├─ course_detail_screen.dart  course page composition
   ├─ course_detail/             header, body, enrolment, related, not found
   ├─ signup_screen.dart         join page
   ├─ join/                      membership panel, form, success state
   ├─ about_screen.dart          about page composition
   ├─ about/                     hero, mission, values, timeline, team, FAQ
   └─ not_found_screen.dart      404
```

Each page is assembled from small section widgets, so a section can be edited without touching the
rest of the page.

## Customising

- **Courses:** edit `lib/data/courses.dart`. Slugs become URLs automatically.
- **Copy, mentors, FAQs:** edit `lib/data/site_data.dart`.
- **Brand colours and type:** edit `lib/theme.dart`.
- **Membership backend:** replace the implementation in
  `lib/services/membership_service.dart`; the UI depends only on `register`, `members` and
  `totalMembers`.

## Testing

```bash
flutter analyze
flutter test
```

Widget tests cover the landing page and catalogue search.
