import 'package:flutter/material.dart';
import '../models/academic.dart';
import 'supabase_service.dart';

/**
 * AcademicService manages the complete academic hierarchy for Telecom Club:
 * Academic Year → Semester → Subject → Chapter → Lesson
 *
 * Responsibilities:
 * - Load and cache all academic data from Supabase PostgreSQL
 * - Provide hierarchical navigation (year → semester → subject → chapter → lesson)
 * - Admin CRUD operations for managing curriculum content
 * - Error handling and loading state management
 *
 * Data Flow:
 * Supabase DB → Service Model (AcademicYear/Semester/Subject/Chapter/Lesson) → Widget UI
 *
 * Key Features:
 * - All data fetched dynamically from Supabase (not hardcoded)
 * - Row Level Security enforced via backend policies
 * - Admin can add/edit/delete years, semesters, subjects, chapters, lessons
 * - Students can browse and read through the full hierarchy
 * - Loading and error states for robust UI
 */
class AcademicService extends ChangeNotifier {
  /// Private constructor enforced via singleton pattern
  AcademicService._();

  /// Singleton instance for service access across the app
  static final AcademicService instance = AcademicService._();

  // ===== PRIVATE STATE =====

  /// List of all active academic years (years 1-5)
  List<AcademicYear> _years = [];

  /// List of all active semesters (filtered by current year selection)
  List<Semester> _semesters = [];

  /// List of all active subjects (filtered by current semester selection)
  List<Subject> _subjects = [];

  /// Complete active subject catalogue with year/semester context, loaded
  /// from Supabase for the Courses page and the home page.
  List<SubjectListing> _catalogue = [];

  /// List of all active chapters (filtered by current subject selection)
  List<Chapter> _chapters = [];

  /// List of all active lessons (filtered by current chapter selection)
  List<Lesson> _lessons = [];

  /// Current loading state - shows spinner/placeholder during data fetches
  bool _isLoading = false;

  /// Error message for display when data fetch fails
  String? _errorMessage;

  // ===== PUBLIC GETTERS =====

  /// Returns unmodifiable list of all academic years (years 1-5)
  List<AcademicYear> get years => List.unmodifiable(_years);

  /// Returns unmodifiable list of all active semesters
  List<Semester> get semesters => List.unmodifiable(_semesters);

  /// Returns unmodifiable list of all active subjects
  List<Subject> get subjects => List.unmodifiable(_subjects);

  /// Returns unmodifiable list of every active subject with its year and
  /// semester, sorted by year, then semester, then display order.
  List<SubjectListing> get catalogue => List.unmodifiable(_catalogue);

  /// Returns unmodifiable list of all active chapters
  List<Chapter> get chapters => List.unmodifiable(_chapters);

  /// Returns unmodifiable list of all active lessons
  List<Lesson> get lessons => List.unmodifiable(_lessons);

  /// True if any data is currently being fetched from Supabase
  bool get isLoading => _isLoading;

  /// Error message if last operation failed, null if successful
  String? get errorMessage => _errorMessage;

  // ===== DATA LOADING METHODS =====

  /// Load every active subject with its parent semester and academic year.
  ///
  /// This powers the real course catalogue (Courses page + home page), so the
  /// website shows the same subjects that are stored in Supabase instead of
  /// hardcoded sample courses.
  Future<void> loadCatalogue() async {
    _setLoading(true);
    _clearError();

    try {
      final response = await SupabaseService.instance.db
          .from('subjects')
          .select(
            '*, semesters(semester_number, title, '
            'academic_years(year_number, title))',
          )
          .eq('is_active', true)
          .order('display_order');

      final listings = (response as List)
          .map(
            (json) =>
                SubjectListing.fromJson(json as Map<String, dynamic>),
          )
          .where((item) => item.yearNumber > 0 && item.semesterNumber > 0)
          .toList();

      listings.sort((a, b) {
        final yearCompare = a.yearNumber.compareTo(b.yearNumber);
        if (yearCompare != 0) return yearCompare;
        final semesterCompare = a.semesterNumber.compareTo(b.semesterNumber);
        if (semesterCompare != 0) return semesterCompare;
        final orderCompare = a.subject.displayOrder.compareTo(
          b.subject.displayOrder,
        );
        if (orderCompare != 0) return orderCompare;
        return a.subject.title.compareTo(b.subject.title);
      });

      _catalogue = listings;
      notifyListeners();
    } catch (e) {
      _errorMessage =
          'Could not load courses from the database. Check your connection and try again.';
      debugPrint('Error loading course catalogue: $e');
    } finally {
      _setLoading(false);
    }
  }

  /**
   * Load all active academic years from Supabase.
   *
   * Fetches years where is_active = true, sorted by display_order.
   * Updates internal _years state and notifies listeners (UI rebuild).
   *
   * Typical usage: Call on app startup or when user navigates to learning dashboard.
   */
  Future<void> loadYears() async {
    _setLoading(true);
    _clearError();

    try {
      // Query Supabase: select from academic_years where active, order by display
      final response = await SupabaseService.instance.db
          .from('academic_years')
          .select()
          .eq('is_active', true)
          .order('display_order');

      // Convert JSON response to AcademicYear model objects
      _years = (response as List)
          .map((json) => AcademicYear.fromJson(json as Map<String, dynamic>))
          .toList();

      notifyListeners(); // Trigger UI rebuild with new data
    } catch (e) {
      // Log error and set user-friendly message
      _errorMessage = 'Failed to load academic years';
      debugPrint('Error loading years: $e');
    } finally {
      _setLoading(false); // Always clear loading state
    }
  }

  /**
   * Load all active semesters for a specific academic year.
   *
   * @param academicYearId UUID of the parent academic year
   * Fetches semesters where academic_year_id matches and is_active = true,
   * sorted by semester_number (1 then 2).
   *
   * Typical usage: Call after loadYears() when user selects a year,
   * then display semester navigation buttons.
   */
  Future<void> loadSemesters(String academicYearId) async {
    _setLoading(true);
    _clearError();

    try {
      // Query Supabase: select from semesters matching year, filter active, order by number
      final response = await SupabaseService.instance.db
          .from('semesters')
          .select()
          .eq('academic_year_id', academicYearId)
          .eq('is_active', true)
          .order('semester_number');

      _semesters = (response as List)
          .map((json) => Semester.fromJson(json as Map<String, dynamic>))
          .toList();

      notifyListeners();
    } catch (e) {
      _errorMessage = 'Failed to load semesters';
      debugPrint('Error loading semesters: $e');
    } finally {
      _setLoading(false);
    }
  }

  /**
   * Load all active subjects for a specific semester.
   *
   * @param semesterId UUID of the parent semester
   * Fetches subjects where semester_id matches and is_active = true,
   * sorted by display_order.
   *
   * Typical usage: Call after loadSemesters() when user selects a semester,
   * then display subject list grid or list.
   */
  Future<void> loadSubjects(String semesterId) async {
    _setLoading(true);
    _clearError();

    try {
      // Query Supabase: select from subjects matching semester, filter active, order
      final response = await SupabaseService.instance.db
          .from('subjects')
          .select()
          .eq('semester_id', semesterId)
          .eq('is_active', true)
          .order('display_order');

      _subjects = (response as List)
          .map((json) => Subject.fromJson(json as Map<String, dynamic>))
          .toList();

      notifyListeners();
    } catch (e) {
      _errorMessage = 'Failed to load subjects';
      debugPrint('Error loading subjects: $e');
    } finally {
      _setLoading(false);
    }
  }

  /**
   * Load all active chapters for a specific subject.
   *
   * @param subjectId UUID of the parent subject
   * Fetches chapters where subject_id matches and is_active = true,
   * sorted by chapter_number.
   *
   * Typical usage: Call after loadSubjects() when user selects a subject,
   * then display chapter navigation or list.
   */
  Future<void> loadChapters(String subjectId) async {
    _setLoading(true);
    _clearError();

    try {
      // Query Supabase: select from chapters matching subject, filter active, order
      final response = await SupabaseService.instance.db
          .from('chapters')
          .select()
          .eq('subject_id', subjectId)
          .eq('is_active', true)
          .order('chapter_number');

      _chapters = (response as List)
          .map((json) => Chapter.fromJson(json as Map<String, dynamic>))
          .toList();

      notifyListeners();
    } catch (e) {
      _errorMessage = 'Failed to load chapters';
      debugPrint('Error loading chapters: $e');
    } finally {
      _setLoading(false);
    }
  }

  /**
   * Load all active lessons for a specific chapter.
   *
   * @param chapterId UUID of the parent chapter
   * Fetches lessons where chapter_id matches and is_active = true,
   * sorted by lesson_number.
   *
   * Typical usage: Call after loadChapters() when user selects a chapter,
   * then display the lesson reading interface.
   */
  Future<void> loadLessons(String chapterId) async {
    _setLoading(true);
    _clearError();

    try {
      // Query Supabase: select from lessons matching chapter, filter active, order
      final response = await SupabaseService.instance.db
          .from('lessons')
          .select()
          .eq('chapter_id', chapterId)
          .eq('is_active', true)
          .order('lesson_number');

      _lessons = (response as List)
          .map((json) => Lesson.fromJson(json as Map<String, dynamic>))
          .toList();

      notifyListeners();
    } catch (e) {
      _errorMessage = 'Failed to load lessons';
      debugPrint('Error loading lessons: $e');
    } finally {
      _setLoading(false);
    }
  }

  /**
   * Get a single academic year by its UUID ID.
   *
   * Fetches one year record from Supabase using primary key lookup.
   * Uses .single() to ensure exactly one result, throws if 0 or >1 found.
   *
   * @param id UUID string of the academic year to retrieve
   * @return AcademicYear? The year object, or null if not found
   */
  Future<AcademicYear?> getYear(String id) async {
    try {
      final response = await SupabaseService.instance.db
          .from('academic_years')
          .select()
          .eq('id', id)
          .single();

      return AcademicYear.fromJson(response);
    } catch (e) {
      debugPrint('Error getting year: $e');
      return null;
    }
  }

  /**
   * Get a single semester by its UUID ID.
   *
   * @param id UUID string of the semester to retrieve
   * @return Semester? The semester object, or null if not found
   */
  Future<Semester?> getSemester(String id) async {
    try {
      final response = await SupabaseService.instance.db
          .from('semesters')
          .select()
          .eq('id', id)
          .single();

      return Semester.fromJson(response);
    } catch (e) {
      debugPrint('Error getting semester: $e');
      return null;
    }
  }

  /**
   * Get a single subject by its UUID ID.
   *
   * @param id UUID string of the subject to retrieve
   * @return Subject? The subject object, or null if not found
   */
  Future<Subject?> getSubject(String id) async {
    try {
      final response = await SupabaseService.instance.db
          .from('subjects')
          .select()
          .eq('id', id)
          .single();

      return Subject.fromJson(response);
    } catch (e) {
      debugPrint('Error getting subject: $e');
      return null;
    }
  }

  /**
   * Get a single chapter by its UUID ID.
   *
   * @param id UUID string of the chapter to retrieve
   * @return Chapter? The chapter object, or null if not found
   */
  Future<Chapter?> getChapter(String id) async {
    try {
      final response = await SupabaseService.instance.db
          .from('chapters')
          .select()
          .eq('id', id)
          .single();

      return Chapter.fromJson(response);
    } catch (e) {
      debugPrint('Error getting chapter: $e');
      return null;
    }
  }

  /**
   * Get a single lesson by its UUID ID.
   *
   * @param id UUID string of the lesson to retrieve
   * @return Lesson? The lesson object, or null if not found
   */
  Future<Lesson?> getLesson(String id) async {
    try {
      final response = await SupabaseService.instance.db
          .from('lessons')
          .select()
          .eq('id', id)
          .single();

      return Lesson.fromJson(response);
    } catch (e) {
      debugPrint('Error getting lesson: $e');
      return null;
    }
  }

  /**
   * Get a subject with its full hierarchy embedded.
   *
   * This method fetches the subject and ALL its nested data:
   * - The subject details
   * - All chapters belonging to this subject
   * - All lessons within each chapter (embedded via 'lessons(*)')
   *
   * Useful for displaying a subject's complete curriculum on one page.
   *
   * @param subjectId UUID string of the subject to retrieve full hierarchy for
   * @return Map<String, dynamic>? Contains 'subject' and 'chapters' keys,
   *         or null if subject not found
   *
   * Example result structure:
   * {
   *   'subject': { Subject model ... },
   *   'chapters': [
   *     { Chapter model with embedded lessons ... },
   *     { Chapter model with embedded lessons ... },
   *   ]
   * }
   */
  Future<Map<String, dynamic>?> getSubjectHierarchy(String subjectId) async {
    try {
      // First get the subject basic info
      final subject = await getSubject(subjectId);
      if (subject == null) return null;

      // Then get chapters with ALL lessons embedded inside each chapter
      // The '*, lessons(*)' syntax tells Supabase to expand the lessons relationship
      final chaptersResponse = await SupabaseService.instance.db
          .from('chapters')
          .select('*, lessons(*)') // Expand lessons within each chapter
          .eq('subject_id', subjectId)
          .eq('is_active', true)
          .order('chapter_number');

      return {
        'subject': subject,
        'chapters': chaptersResponse,
      };
    } catch (e) {
      debugPrint('Error getting subject hierarchy: $e');
      return null;
    }
  }

  // ===== ADMIN CRUD METHODS =====

  /**
   * Create a new academic year (Admin only).
   *
   * @param title Human-readable title, e.g. "YEAR 1 – FOUNDATION STUDIES"
   * @param description Optional description of the year's focus
   * @return AcademicYear? The created year object, or null if failed
   *
   * Admin must have role='admin' in their profile for this to succeed.
   * The year is inserted with is_active=true by default.
   */
  Future<AcademicYear?> createYear(String title, [String description = '']) async {
    _setLoading(true);
    _clearError();

    try {
      // Insert new year into Supabase with provided title/description, is_active=true
      final response = await SupabaseService.instance.db
          .from('academic_years')
          .insert({'title': title, 'description': description, 'is_active': true})
          .select()
          .single();

      final newYear = AcademicYear.fromJson(response);
      _years.add(newYear); // Add to local state for immediate UI update
      notifyListeners();
      return newYear;
    } catch (e) {
      _errorMessage = 'Failed to create academic year';
      debugPrint('Error creating year: $e');
      return null;
    } finally {
      _setLoading(false);
    }
  }

  /**
   * Update an existing academic year (Admin only).
   *
   * @param year The AcademicYear object with updated fields
   * @return Future<bool> true if successful, false if failed
   *
   * Updates both the Supabase database record and the local _years state.
   * Uses year.toJson() to convert model to database-compatible map.
   */
  Future<bool> updateYear(AcademicYear year) async {
    try {
      // Update the record in Supabase database
      await SupabaseService.instance.db
          .from('academic_years')
          .update(year.toJson())
          .eq('id', year.id);

      // Update the local state - find and replace the year with same ID
      final index = _years.indexWhere((y) => y.id == year.id);
      if (index != -1) {
        _years[index] = year;
        notifyListeners(); // Notify UI of the change
      }
      return true;
    } catch (e) {
      _errorMessage = 'Failed to update academic year';
      debugPrint('Error updating year: $e');
      return false;
    }
  }

  /**
   * Delete an academic year (Admin only).
   *
   * @param id UUID string of the year to delete
   * @return Future<bool> true if successful, false if failed
   *
   * Also cascades to delete associated semesters, subjects, chapters, and lessons
   * due to Supabase ON DELETE CASCADE foreign key relationships defined in schema.
   */
  Future<bool> deleteYear(String id) async {
    try {
      // Delete from Supabase - cascading deletes handle child records via DB schema
      await SupabaseService.instance.db
          .from('academic_years')
          .delete()
          .eq('id', id);

      // Remove from local state
      _years.removeWhere((y) => y.id == id);
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = 'Failed to delete academic year';
      debugPrint('Error deleting year: $e');
      return false;
    }
  }

  /**
   * Create a new semester within an academic year (Admin only).
   *
   * @param semester The Semester object to create (must have academicYearId set)
   * @return Semester? The created semester object, or null if failed
   *
   * The semester is inserted with all its fields including the academic_year_id
   * foreign key linking it to the parent year.
   */
  Future<Semester?> createSemester(Semester semester) async {
    _setLoading(true);
    _clearError();

    try {
      // Insert semester with all fields including the foreign key
      final response = await SupabaseService.instance.db
          .from('semesters')
          .insert(semester.toJson())
          .select()
          .single();

      final newSemester = Semester.fromJson(response);
      _semesters.add(newSemester);
      notifyListeners();
      return newSemester;
    } catch (e) {
      _errorMessage = 'Failed to create semester';
      debugPrint('Error creating semester: $e');
      return null;
    } finally {
      _setLoading(false);
    }
  }

  /**
   * Update an existing semester (Admin only).
   *
   * @param semester The Semester object with updated fields
   * @return Future<bool> true if successful, false if failed
   *
   * Updates both Supabase database record and local _semesters state.
   */
  Future<bool> updateSemester(Semester semester) async {
    try {
      // Update database record
      await SupabaseService.instance.db
          .from('semesters')
          .update(semester.toJson())
          .eq('id', semester.id);

      // Update local state
      final index = _semesters.indexWhere((s) => s.id == semester.id);
      if (index != -1) {
        _semesters[index] = semester;
        notifyListeners();
      }
      return true;
    } catch (e) {
      _errorMessage = 'Failed to update semester';
      debugPrint('Error updating semester: $e');
      return false;
    }
  }

  /**
   * Delete an existing semester (Admin only).
   *
   * @param id UUID string of the semester to delete
   * @return Future<bool> true if successful, false if failed
   *
   * Cascading delete via Supabase foreign key relationships will remove
   * associated subjects, chapters, and lessons.
   */
  Future<bool> deleteSemester(String id) async {
    try {
      // Delete from Supabase - cascading handles child records
      await SupabaseService.instance.db
          .from('semesters')
          .delete()
          .eq('id', id);

      // Remove from local state
      _semesters.removeWhere((s) => s.id == id);
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = 'Failed to delete semester';
      debugPrint('Error deleting semester: $e');
      return false;
    }
  }

  /**
   * Create a new subject within a semester (Admin only).
   *
   * @param subject The Subject object to create (must have semesterId set)
   * @return Subject? The created subject object, or null if failed
   *
   * The subject is inserted with all fields including the semester_id
   * foreign key linking it to the parent semester.
   */
  Future<Subject?> createSubject(Subject subject) async {
    _setLoading(true);
    _clearError();

    try {
      // Insert subject with all fields including the foreign key
      final response = await SupabaseService.instance.db
          .from('subjects')
          .insert(subject.toJson())
          .select()
          .single();

      final newSubject = Subject.fromJson(response);
      _subjects.add(newSubject);
      notifyListeners();
      return newSubject;
    } catch (e) {
      _errorMessage = 'Failed to create subject';
      debugPrint('Error creating subject: $e');
      return null;
    } finally {
      _setLoading(false);
    }
  }

  /**
   * Update an existing subject (Admin only).
   *
   * @param subject The Subject object with updated fields
   * @return Future<bool> true if successful, false if failed
   *
   * Updates both Supabase database and local _subjects state.
   */
  Future<bool> updateSubject(Subject subject) async {
    try {
      // Update database record
      await SupabaseService.instance.db
          .from('subjects')
          .update(subject.toJson())
          .eq('id', subject.id);

      // Update local state
      final index = _subjects.indexWhere((s) => s.id == subject.id);
      if (index != -1) {
        _subjects[index] = subject;
        notifyListeners();
      }
      return true;
    } catch (e) {
      _errorMessage = 'Failed to update subject';
      debugPrint('Error updating subject: $e');
      return false;
    }
  }

  /**
   * Delete an existing subject (Admin only).
   *
   * @param id UUID string of the subject to delete
   * @return Future<bool> true if successful, false if failed
   *
   * Cascading delete via Supabase foreign key relationships will remove
   * associated chapters and lessons.
   */
  Future<bool> deleteSubject(String id) async {
    try {
      // Delete from Supabase - cascading handles child records
      await SupabaseService.instance.db
          .from('subjects')
          .delete()
          .eq('id', id);

      // Remove from local state
      _subjects.removeWhere((s) => s.id == id);
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = 'Failed to delete subject';
      debugPrint('Error deleting subject: $e');
      return false;
    }
  }

  /**
   * Create a new chapter within a subject (Admin only).
   *
   * @param chapter The Chapter object to create (must have subjectId set)
   * @return Chapter? The created chapter object, or null if failed
   *
   * The chapter is inserted with all fields including the subject_id
   * foreign key linking it to the parent subject.
   */
  Future<Chapter?> createChapter(Chapter chapter) async {
    _setLoading(true);
    _clearError();

    try {
      // Insert chapter with all fields including the foreign key
      final response = await SupabaseService.instance.db
          .from('chapters')
          .insert(chapter.toJson())
          .select()
          .single();

      final newChapter = Chapter.fromJson(response);
      _chapters.add(newChapter);
      notifyListeners();
      return newChapter;
    } catch (e) {
      _errorMessage = 'Failed to create chapter';
      debugPrint('Error creating chapter: $e');
      return null;
    } finally {
      _setLoading(false);
    }
  }

  /**
   * Update an existing chapter (Admin only).
   *
   * @param chapter The Chapter object with updated fields
   * @return Future<bool> true if successful, false if failed
   *
   * Updates both Supabase database and local _chapters state.
   */
  Future<bool> updateChapter(Chapter chapter) async {
    try {
      // Update database record
      await SupabaseService.instance.db
          .from('chapters')
          .update(chapter.toJson())
          .eq('id', chapter.id);

      // Update local state
      final index = _chapters.indexWhere((c) => c.id == chapter.id);
      if (index != -1) {
        _chapters[index] = chapter;
        notifyListeners();
      }
      return true;
    } catch (e) {
      _errorMessage = 'Failed to update chapter';
      debugPrint('Error updating chapter: $e');
      return false;
    }
  }

  /**
   * Delete an existing chapter (Admin only).
   *
   * @param id UUID string of the chapter to delete
   * @return Future<bool> true if successful, false if failed
   *
   * Cascading delete via Supabase foreign key relationships will remove
   * associated lessons.
   */
  Future<bool> deleteChapter(String id) async {
    try {
      // Delete from Supabase - cascading handles child records (lessons)
      await SupabaseService.instance.db
          .from('chapters')
          .delete()
          .eq('id', id);

      // Remove from local state
      _chapters.removeWhere((c) => c.id == id);
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = 'Failed to delete chapter';
      debugPrint('Error deleting chapter: $e');
      return false;
    }
  }

  /**
   * Create a new lesson within a chapter (Admin only).
   *
   * @param lesson The Lesson object to create (must have chapterId set)
   * @return Lesson? The created lesson object, or null if failed
   *
   * The lesson is inserted with all fields including the chapter_id
   * foreign key linking it to the parent chapter.
   *
   * Note: Lessons can contain rich content including:
   * - Markdown/text content
   * - Image URLs
   * - LaTeX equations
   * - Code examples with syntax highlighting
   * - Video URLs
   * - Practice exercises
   * - Reference lists
   */
  Future<Lesson?> createLesson(Lesson lesson) async {
    _setLoading(true);
    _clearError();

    try {
      // Insert lesson with all content fields including the foreign key
      final response = await SupabaseService.instance.db
          .from('lessons')
          .insert(lesson.toJson())
          .select()
          .single();

      final newLesson = Lesson.fromJson(response);
      _lessons.add(newLesson);
      notifyListeners();
      return newLesson;
    } catch (e) {
      _errorMessage = 'Failed to create lesson';
      debugPrint('Error creating lesson: $e');
      return null;
    } finally {
      _setLoading(false);
    }
  }

  /**
   * Update an existing lesson (Admin only).
   *
   * @param lesson The Lesson object with updated fields
   * @return Future<bool> true if successful, false if failed
   *
   * Updates both Supabase database and local _lessons state.
   * Can update any combination of: content, images, equations, videos, etc.
   */
  Future<bool> updateLesson(Lesson lesson) async {
    try {
      // Update database record with all lesson fields
      await SupabaseService.instance.db
          .from('lessons')
          .update(lesson.toJson())
          .eq('id', lesson.id);

      // Update local state
      final index = _lessons.indexWhere((l) => l.id == lesson.id);
      if (index != -1) {
        _lessons[index] = lesson;
        notifyListeners();
      }
      return true;
    } catch (e) {
      _errorMessage = 'Failed to update lesson';
      debugPrint('Error updating lesson: $e');
      return false;
    }
  }

  /**
   * Delete an existing lesson (Admin only).
   *
   * @param id UUID string of the lesson to delete
   * @return Future<bool> true if successful, false if failed
   *
   * Removes the lesson from Supabase and local state.
   * Note: If the parent chapter is deleted, lessons are cascade-deleted by DB.
   */
  Future<bool> deleteLesson(String id) async {
    try {
      // Delete from Supabase
      await SupabaseService.instance.db
          .from('lessons')
          .delete()
          .eq('id', id);

      // Remove from local state
      _lessons.removeWhere((l) => l.id == id);
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = 'Failed to delete lesson';
      debugPrint('Error deleting lesson: $e');
      return false;
    }
  }

  // ===== INTERNAL HELPERS =====

  /**
   * Set the loading state and notify listeners.
   *
   * Used internally to show spinners or placeholders while data fetches occur.
   * @param loading true to show loading state, false to hide it
   */
  void _setLoading(bool loading) {
    _isLoading = loading;
    notifyListeners();
  }

  /**
   * Clear the current error message.
   *
   * Called at the start of each data operation to reset error state
   * before attempting the new operation.
   */
  void _clearError() {
    _errorMessage = null;
  }
}