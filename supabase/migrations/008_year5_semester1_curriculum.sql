-- ============================================
-- 008: Year 5 Semester 1 curriculum
-- ============================================
-- The original seed (001) only created placeholder Year 5 semesters with
-- is_active = false and no subjects, so the app showed 0 subjects for Year 5.
--
-- This migration:
--   1. Activates Year 5 Semester 1 and fills its description.
--   2. Seeds the 7 Year 5 Semester 1 subjects:
--        Embedded System, English, Industrial Network,
--        Network Administrator, Optical Communication,
--        Project Management, Telecom System and Network.
--
-- Notes:
--   - Safe to run more than once: subjects are skipped when the same title
--     already exists in Year 5 Semester 1.
--   - Codes can be edited later in Supabase Table Editor (public.subjects).
--   - Year 5 Semester 2 stays inactive until its subjects are provided.
--   - Do NOT edit 001_initial_schema.sql or 007_year3_curriculum.sql; they are already applied.

-- 1. Year 5 Semester 1: active + description
INSERT INTO semesters (
  academic_year_id,
  semester_number,
  title,
  description,
  display_order,
  is_active
)
SELECT
  id,
  1,
  'Semester 1',
  'Embedded System, English, Industrial Network, Network Administrator, Optical Communication, Project Management, Telecom System and Network',
  1,
  true
FROM academic_years
WHERE year_number = 5
ON CONFLICT (academic_year_id, semester_number) DO UPDATE
SET title = EXCLUDED.title,
    description = EXCLUDED.description,
    display_order = EXCLUDED.display_order,
    is_active = true;

-- 2. Year 5 Semester 1 subjects
WITH year5_sem1 AS (
  SELECT s.id
  FROM semesters s
  JOIN academic_years y ON y.id = s.academic_year_id
  WHERE y.year_number = 5 AND s.semester_number = 1
),
new_subjects (code, title, description, display_order) AS (
  VALUES
    ('EMS-501', 'Embedded System', 'Embedded system architecture, real-time operating systems, microcontrollers, and hardware-software co-design', 1),
    ('LANG-EN-501', 'English', 'Advanced technical English communication for telecom and network engineering professionals', 2),
    ('NET-501', 'Industrial Network', 'Industrial communication protocols, fieldbus systems, PROFINET, EtherCAT, and industrial IoT networking', 3),
    ('NET-502', 'Network Administrator', 'Network administration, monitoring, troubleshooting, configuration management, and network services', 4),
    ('OPT-501', 'Optical Communication', 'Optical fiber principles, components, WDM systems, optical networks, and link budget analysis', 5),
    ('MGMT-501', 'Project Management', 'Project planning, scheduling, risk management, Agile/Scrum, and telecom project lifecycle', 6),
    ('TEL-501', 'Telecom System and Network', 'Telecommunication system architecture, switching, signaling, core network, and next-gen telecom networks', 7)
)
INSERT INTO subjects (
  semester_id,
  code,
  title,
  description,
  display_order,
  is_active
)
SELECT
  y.id,
  n.code,
  n.title,
  n.description,
  n.display_order,
  true
FROM year5_sem1 y
CROSS JOIN new_subjects n
WHERE NOT EXISTS (
  SELECT 1
  FROM subjects s
  WHERE s.semester_id = y.id
    AND lower(s.title) = lower(n.title)
);

-- Verification (run separately in SQL Editor):
-- SELECT y.year_number, s.semester_number, sub.display_order, sub.code, sub.title
-- FROM subjects sub
-- JOIN semesters s ON s.id = sub.semester_id
-- JOIN academic_years y ON y.id = s.academic_year_id
-- WHERE y.year_number = 5
-- ORDER BY s.semester_number, sub.display_order;
-- Expect 7 rows, Semester 1.