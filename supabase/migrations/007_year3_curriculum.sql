-- ============================================
-- 007: Year 3 curriculum from the club programme
-- ============================================
-- The original seed (001) only created placeholder Year 3 semesters with
-- is_active = false and no subjects, so the app showed 0 subjects for Year 3.
--
-- This migration:
--   1. Activates Year 3 Semester 2 (the semester the club curriculum lists
--      below) and fills its description.
--   2. Seeds the 9 Year 3 Semester 2 subjects:
--        Discrete Mathematics, French, OOP, English,
--        Electromagnetic Field and Waveform, Introduction to Computer Networks,
--        Filter Design, Random Process, Microcontroller and Sensors.
--
-- Notes:
--   - Safe to run more than once: subjects are skipped when the same title
--     already exists in Year 3 Semester 2.
--   - Codes can be edited later in Supabase Table Editor (public.subjects).
--   - Year 3 Semester 1 stays inactive until its subjects are provided.
--   - Do NOT edit 001_initial_schema.sql; it is already applied.

-- 1. Year 3 Semester 2: active + description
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
  2,
  'Semester 2',
  'Discrete Mathematics, French, OOP, English, Electromagnetic Field and Waveform, Introduction to Computer Networks, Filter Design, Random Process, Microcontroller and Sensors',
  2,
  true
FROM academic_years
WHERE year_number = 3
ON CONFLICT (academic_year_id, semester_number) DO UPDATE
SET title = EXCLUDED.title,
    description = EXCLUDED.description,
    display_order = EXCLUDED.display_order,
    is_active = true;

-- 2. Year 3 Semester 2 subjects
WITH year3_sem2 AS (
  SELECT s.id
  FROM semesters s
  JOIN academic_years y ON y.id = s.academic_year_id
  WHERE y.year_number = 3 AND s.semester_number = 2
),
new_subjects (code, title, description, display_order) AS (
  VALUES
    ('MATH-301', 'Discrete Mathematics', 'Logic, sets, graphs, combinatorics and proof techniques', 1),
    ('LANG-FR-301', 'French', 'Technical French for engineering students', 2),
    ('CS-301', 'Object-Oriented Programming (OOP)', 'Classes, objects, inheritance, polymorphism and object-oriented design', 3),
    ('LANG-EN-301', 'English', 'Technical English communication for telecom engineers', 4),
    ('EM-301', 'Electromagnetic Field and Waveform', 'Maxwell equations, electromagnetic waves, transmission lines and waveguides', 5),
    ('NET-301', 'Introduction to Computer Networks', 'Network layers, TCP/IP model, addressing, routing and switching basics', 6),
    ('FIL-301', 'Filter Design', 'Analog and digital filter design, frequency response and implementation', 7),
    ('RAND-301', 'Random Process', 'Probability, random variables, stochastic processes and noise', 8),
    ('MCU-301', 'Microcontroller and Sensors', 'Microcontroller architecture, embedded C, sensors and interfacing', 9)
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
FROM year3_sem2 y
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
-- WHERE y.year_number = 3
-- ORDER BY s.semester_number, sub.display_order;
-- Expect 9 rows, Semester 2.
