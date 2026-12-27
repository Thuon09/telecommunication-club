# Password Recovery & Database Backup

Supabase never stores or displays readable passwords. `auth.users.encrypted_password`
holds only a bcrypt hash. So "forgot password" never reads the old password - it
verifies the user's email and writes a **new** hash. Backups protect the data
(including the hashes); they do not let anyone see passwords.

## 1. How forgot password works in this app

1. User opens **Sign in** (`/login`) -> **Forgot password?**.
2. App calls `AuthService.resetPassword(email)` ->
   `supabase.auth.resetPasswordForEmail(email, redirectTo: '<app>/reset-password')`.
3. Supabase emails a one-time link (valid ~1 hour). The response is the same even
   if the email is not registered (prevents account enumeration).
4. The link opens **`/reset-password`** (`lib/screens/reset_password_screen.dart`).
   `supabase_flutter` exchanges the recovery code for a short-lived session.
5. User enters a new password -> `AuthService.updatePassword()` ->
   `auth.updateUser(UserAttributes(password: ...))`. Supabase replaces the hash
   in `auth.users.encrypted_password`.
6. App signs out the recovery session and sends the user to `/login`.

Notes:
- Open the email link in the **same browser** where you requested it (PKCE keeps
  a verifier in that browser's local storage). Another browser shows "Link expired".
- The link is single-use and expires. "Resend" from the login page if needed.
- The reset email is sent by the same email service as sign-up confirmations, so
  the built-in service's **rate limit** applies ("Email rate limit exceeded").

## 2. Supabase settings required for recovery emails to work

### URL Configuration
Dashboard -> **Authentication -> URL Configuration**

- **Site URL**: use your deployed URL in production:
  `https://thuon09.github.io/telecommunication-club/`
  (only use `http://localhost:5000` while developing locally; if Site URL is
  localhost, email links opened on a phone fail or show 404).
- **Redirect URLs** (add all you use):
  - `http://localhost:5000/**` (matches `/reset-password`)
  - `https://thuon09.github.io/telecommunication-club/**` (GitHub Pages deploy)

Use a fixed port in development so the allow-list matches:
```powershell
flutter run -d chrome --web-port 5000
```
The app builds `redirectTo` from the current origin/base path, e.g.
`http://localhost:5000/reset-password`.

> GitHub Pages note: direct deep links like
> `/telecommunication-club/reset-password` rely on the SPA fallback
> (`index.html` copied to `404.html` by `.github/workflows/deploy.yml`). A link
> missing `/telecommunication-club/` hits GitHub's own 404 page.
>
> Cross-device note: PKCE password-reset links only work in the same browser
> that requested them. For signup confirmation, disable **Confirm email** in the
> Supabase dashboard (Authentication → Sign In / Providers → Email) if you want
> users signed in immediately without an email step.

### SMTP (for real users)
Dashboard -> **Project Settings -> Authentication -> SMTP Settings**

The default Supabase sender is for testing only and is heavily rate-limited.
Connect a real provider (Resend, Brevo, SendGrid, Mailgun, ...) with a verified
sender domain, then check **Authentication -> Emails -> Reset Password** template.

## 3. Testing without waiting for email
- Dashboard -> **Authentication -> Users** -> user menu -> send password recovery
  (still uses SMTP / rate limit).
- Or set a temporary known password from the SQL Editor (emergency/testing only):

```sql
UPDATE auth.users
SET encrypted_password = extensions.crypt('TempPass123!', extensions.gen_salt('bf')),
    updated_at = NOW()
WHERE email = 'user@example.com';
```

- Or from a trusted server / Edge Function with the `service_role` key:
  `supabase.auth.admin.updateUserById(userId, attributes: UserAttributes(password: '...'))`.
  Never put `service_role` in the Flutter app.
- Never run `SELECT password FROM ...` - no such column exists by design.

## 4. Backups

What lives where:
- **Auth users + password hashes**: `auth.users` (inside the database)
- **App data**: `public.*` tables (profiles, courses, articles, community, ...)
- **Files**: Storage buckets `avatars`, `resources`, `article-covers`

### Option A - Supabase Dashboard backups (recommended)
- Dashboard -> **Database -> Backups**.
- Paid plans include automated daily backups + restore; Point-in-Time Recovery
  (PITR) is an add-on. Restoring a backup restores auth users and hashes too, so
  existing passwords keep working.
- Free plan projects have no automatic backups - use Option B.

### Option B - Manual dump (works on any plan)
Get the database password from Dashboard -> **Project Settings -> Database**
(do not commit it). Run from a machine with PostgreSQL client tools:

```powershell
# App data + schema (public)
pg_dump "postgresql://postgres:<DB_PASSWORD>@db.ribupjmyruoklzahkoip.supabase.co:5432/postgres" `
  -n public -f backups\public_backup.sql

# Auth users including bcrypt hashes (SENSITIVE - keep private)
pg_dump "postgresql://postgres:<DB_PASSWORD>@db.ribupjmyruoklzahkoip.supabase.co:5432/postgres" `
  -t auth.users --data-only --column-inserts -f backups\auth_users_backup.sql
```

Or with the Supabase CLI: `supabase db dump -f backups\public_backup.sql`.

- `backups/` and `*.dump` are in `.gitignore`; keep dumps encrypted and offline.
- Storage files are not in SQL dumps: download the buckets from Dashboard ->
  **Storage** (or `supabase storage cp -r ss:///avatars backups/avatars`).
- Restoring `auth.users` rows manually is fragile (identities, triggers). Prefer
  Dashboard backups / PITR for a full auth restore; for a single lost account,
  reset the password instead of restoring the whole database.
- Test a restore into a separate Supabase project or the local Docker Postgres
  before relying on it.

### Other safety habits
- Keep the Supabase account owner email secure with 2FA; if you lose dashboard
  access, nobody (including you) can read passwords - recovery is via email or
  Supabase support.
- Do not delete a project to "start over" without exporting data first - deletion
  removes `auth.users` and Storage files.
- Rotate the database password after sharing it or pasting it anywhere.
