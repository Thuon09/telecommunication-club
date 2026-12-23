# Supabase Integration and Engineering Guide

This document serves as the technical reference for integrating Supabase as the Backend-as-a-Service (BaaS) for the Telecom Web project.

## 1. Fundamental Concepts
Supabase provides a PostgreSQL-based backend. As engineers, we leverage it for:
- **Database:** PostgreSQL (Relational data integrity).
- **Authentication:** GoTrue (JSON Web Tokens/OAuth).
- **API:** PostgREST (Auto-generated RESTful/Realtime APIs).
- **Security:** Row Level Security (RLS) (Mandatory for production security).

---

## 2. Phase 1: Project Initialization
*Mapping: Refer to **[Image 1]** for the dashboard UI.*

1.  **Dashboard Access:** Log in to [app.supabase.com](https://app.supabase.com).
2.  **Create Organization:** If not already done, establish your organization entity.
3.  **Project Provisioning:**
    *   Click "New Project."
    *   Select your organization and region (choose a region geographically closest to your target users to minimize latency).
    *   **Database Password:** *Crucial:* Set a strong, unique password. Store this securely in your password manager. **Do not reuse it.**
    *   **Initialization:** Wait for the provisioning process to complete. This allocates the PostgreSQL instance and the GoTrue auth server.

---

## 3. Phase 2: Database Schema Design
We must define our schema with relational integrity in mind.

1.  **SQL Editor:** Navigate to the SQL Editor in the sidebar.
2.  **Schema Definition:** Execute your DDL (Data Definition Language) statements here.
    *   *Example:* Define tables for users, courses, and resources.
    *   *Constraint Enforcement:* Use `FOREIGN KEY` constraints to maintain referential integrity.
3.  **Verification:** Verify table creation in the "Table Editor" tab.

---

## 4. Phase 3: API and Security Configuration
*Mapping: Refer to **[Image 2]** for Project Settings.*

1.  **Project API Keys:**
    *   Navigate to **Project Settings > API**.
    *   **Project URL:** The endpoint for your API calls.
    *   **Anon Key:** Public key for client-side interactions.
    *   **Service Role Key:** Private, administrative key (use ONLY on server-side functions; never expose this in the client).
2.  **Environment Variables:** Create a `.env` file in `d:\telecom_web\` (ensure it is added to `.gitignore`):
    ```env
    SUPABASE_URL=your_project_url_here
    SUPABASE_ANON_KEY=your_anon_key_here
    ```

---

## 5. Phase 4: Flutter/Dart Integration
We use the `supabase_flutter` package to interact with the backend.

1.  **Dependency Addition:** Update `pubspec.yaml`:
    ```yaml
    dependencies:
      supabase_flutter: ^2.0.0
    ```
2.  **Client Initialization:** In `lib/main.dart`, initialize the client before running the app:
    ```dart
    import 'package:supabase_flutter/supabase_flutter.dart';

    void main() async {
      WidgetsFlutterBinding.ensureInitialized();
      await Supabase.initialize(
        url: 'YOUR_SUPABASE_URL',
        anonKey: 'YOUR_SUPABASE_ANON_KEY',
      );
      runApp(const MyApp());
    }
    ```

---

## 6. Phase 5: Engineering Security (Row Level Security)
This is the most critical step for production-ready systems. **RLS is disabled by default**; you must enable it on every table.

1.  **Enable RLS:** In the Table Editor, select your table and toggle "Enable RLS."
2.  **Define Policies:**
    *   *Principle of Least Privilege:* Users should only access the data they own.
    *   *Example Policy (Select access):*
        ```sql
        CREATE POLICY "Users can view their own data" ON your_table_name
        FOR SELECT USING (auth.uid() = user_id);
        ```

---

## 7. Verification Steps
1.  **Connection Test:** In `main.dart`, check if `Supabase.instance.client` is initialized correctly.
2.  **Auth Test:** Attempt a simple sign-up/sign-in flow and check the "Authentication > Users" section in the dashboard.
3.  **Database Test:** Perform a `select` operation in the app and verify the request in the "API > Logs" section in the dashboard.
