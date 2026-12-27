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

  /// Full admin curriculum tree (includes inactive rows) used by the admin
  /// dashboard to manage every level of the hierarchy.
  List<CurriculumYear> _adminTree = [];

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

  /// Full curriculum tree for the admin dashboard.
  List<CurriculumYear> get adminTree => List.unmodifiable(_adminTree);

  /// True if any data is currently being fetched from Supabase
  bool get isLoading => _isLoading;

  /// Error message if last operation failed, null if successful
  String? get errorMessage => _errorMessage;

  // ===== DATA LOADING METHODS =====

  /// Load every active subject with its parent semester and academic year.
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
          .order('display_order', ascending: true);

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

  /// Load all active academic years from Supabase.
  Future<void> loadYears() async {
    _setLoading(true);
    _clearError();

    try {
      final response = await SupabaseService.instance.db
          .from('academic_years')
          .select()
          .eq('is_active', true)
          .order('display_order', ascending: true);

      _years = (response as List)
          .map((json) => AcademicYear.fromJson(json as Map<String, dynamic>))
          .toList()
        ..sort((a, b) => a.yearNumber.compareTo(b.yearNumber));

      notifyListeners();
    } catch (e) {
      _errorMessage = 'Failed to load academic years';
      debugPrint('Error loading years: $e');
    } finally {
      _setLoading(false);
    }
  }

  /// Load all active semesters for a specific academic year.
  Future<void> loadSemesters(String academicYearId) async {
    _setLoading(true);
    _clearError();

    try {
      final response = await SupabaseService.instance.db
          .from('semesters')
          .select()
          .eq('academic_year_id', academicYearId)
          .eq('is_active', true)
          .order('semester_number', ascending: true);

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

  /// Load all active subjects for a specific semester.
  Future<void> loadSubjects(String semesterId) async {
    _setLoading(true);
    _clearError();

    try {
      final response = await SupabaseService.instance.db
          .from('subjects')
          .select()
          .eq('semester_id', semesterId)
          .eq('is_active', true)
          .order('display_order', ascending: true);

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

  /// Load all active chapters for a specific subject.
  Future<void> loadChapters(String subjectId) async {
    _setLoading(true);
    _clearError();

    try {
      final response = await SupabaseService.instance.db
          .from('chapters')
          .select()
          .eq('subject_id', subjectId)
          .eq('is_active', true)
          .order('chapter_number', ascending: true);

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

  /// Load all active lessons for a specific chapter.
  Future<void> loadLessons(String chapterId) async {
    _setLoading(true);
    _clearError();

    try {
      final response = await SupabaseService.instance.db
          .from('lessons')
          .select()
          .eq('chapter_id', chapterId)
          .eq('is_active', true)
          .order('lesson_number', ascending: true);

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

  /// Load the complete curriculum hierarchy (including inactive rows) for the
  /// admin dashboard. Every level is embedded in a single nested query.
  Future<void> loadAdminTree() async {
    _setLoading(true);
    _clearError();

    try {
      final response = await SupabaseService.instance.db
          .from('academic_years')
          .select('*, semesters(*, subjects(*, chapters(*, lessons(*))))');

      final tree = (response as List)
          .whereType<Map>()
          .map(
            (json) =>
                CurriculumYear.fromJson(Map<String, dynamic>.from(json)),
          )
          .toList()
        ..sort((a, b) {
          final number = a.year.yearNumber.compareTo(b.year.yearNumber);
          if (number != 0) return number;
          return a.year.displayOrder.compareTo(b.year.displayOrder);
        });

      _adminTree = tree;
      _years = tree.map((node) => node.year).toList();
      notifyListeners();
    } catch (e) {
      _errorMessage = 'Failed to load the curriculum hierarchy';
      debugPrint('Error loading curriculum tree: $e');
      notifyListeners();
    } finally {
      _setLoading(false);
    }
  }

  /// Get a single academic year by its UUID ID.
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

  /// Get a single semester by its UUID ID.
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

  /// Get a single subject by its UUID ID.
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

  /// Get a single chapter by its UUID ID.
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

  /// Get a single lesson by its UUID ID.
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

  /// Get a subject with its full hierarchy embedded.
  Future<Map<String, dynamic>?> getSubjectHierarchy(String subjectId) async {
    try {
      final subject = await getSubject(subjectId);
      if (subject == null) return null;

      final chaptersResponse = await SupabaseService.instance.db
          .from('chapters')
          .select('*, lessons(*)')
          .eq('subject_id', subjectId)
          .eq('is_active', true)
          .order('chapter_number', ascending: true);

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

  /// Create a new academic year.
  Future<AcademicYear?> createYear({
    required int yearNumber,
    required String title,
    String description = '',
    int? displayOrder,
  }) async {
    _setLoading(true);
    _clearError();

    try {
      final response = await SupabaseService.instance.db
          .from('academic_years')
          .insert({
            'year_number': yearNumber,
            'title': title.trim(),
            'description': description.trim(),
            'is_active': true,
            'display_order': displayOrder ?? yearNumber,
          })
          .select()
          .single();

      final newYear = AcademicYear.fromJson(response);
      _years = [..._years.where((y) => y.id != newYear.id), newYear]
        ..sort((a, b) => a.yearNumber.compareTo(b.yearNumber));
      notifyListeners();
      return newYear;
    } catch (e) {
      _errorMessage = _describeFailure('Failed to create academic year', e);
      debugPrint('Error creating year: $e');
      notifyListeners();
      return null;
    } finally {
      _setLoading(false);
    }
  }

  /// Update an existing academic year.
  Future<bool> updateYear(AcademicYear year) async {
    _clearError();
    try {
      final response = await SupabaseService.instance.db
          .from('academic_years')
          .update(_updatePayload(year.toJson()))
          .eq('id', year.id)
          .select()
          .single();

      final updated = AcademicYear.fromJson(response);
      final index = _years.indexWhere((y) => y.id == updated.id);
      if (index != -1) {
        _years[index] = updated;
        _years.sort((a, b) => a.yearNumber.compareTo(b.yearNumber));
      }
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = _describeFailure('Failed to update academic year', e);
      debugPrint('Error updating year: $e');
      notifyListeners();
      return false;
    }
  }

  /// Delete an academic year and all of its children (ON DELETE CASCADE).
  Future<bool> deleteYear(String id) async {
    _clearError();
    try {
      await SupabaseService.instance.db
          .from('academic_years')
          .delete()
          .eq('id', id);

      _years.removeWhere((y) => y.id == id);
      _adminTree.removeWhere((node) => node.year.id == id);
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = _describeFailure('Failed to delete academic year', e);
      debugPrint('Error deleting year: $e');
      notifyListeners();
      return false;
    }
  }

  /// Create a new semester within an academic year.
  Future<Semester?> createSemester(Semester semester) async {
    _setLoading(true);
    _clearError();

    try {
      final response = await SupabaseService.instance.db
          .from('semesters')
          .insert(_insertPayload(semester.toJson(), includeId: true))
          .select()
          .single();

      final newSemester = Semester.fromJson(response);
      _semesters = [
        ..._semesters.where((s) => s.id != newSemester.id),
        newSemester,
      ]..sort((a, b) => a.semesterNumber.compareTo(b.semesterNumber));
      notifyListeners();
      return newSemester;
    } catch (e) {
      _errorMessage = _describeFailure('Failed to create semester', e);
      debugPrint('Error creating semester: $e');
      notifyListeners();
      return null;
    } finally {
      _setLoading(false);
    }
  }

  /// Update an existing semester.
  Future<bool> updateSemester(Semester semester) async {
    _clearError();
    try {
      final response = await SupabaseService.instance.db
          .from('semesters')
          .update(_updatePayload(semester.toJson()))
          .eq('id', semester.id)
          .select()
          .single();

      final updated = Semester.fromJson(response);
      final index = _semesters.indexWhere((s) => s.id == updated.id);
      if (index != -1) {
        _semesters[index] = updated;
        _semesters.sort(
          (a, b) => a.semesterNumber.compareTo(b.semesterNumber),
        );
      }
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = _describeFailure('Failed to update semester', e);
      debugPrint('Error updating semester: $e');
      notifyListeners();
      return false;
    }
  }

  /// Delete an existing semester.
  Future<bool> deleteSemester(String id) async {
    _clearError();
    try {
      await SupabaseService.instance.db
          .from('semesters')
          .delete()
          .eq('id', id);

      _semesters.removeWhere((s) => s.id == id);
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = _describeFailure('Failed to delete semester', e);
      debugPrint('Error deleting semester: $e');
      notifyListeners();
      return false;
    }
  }

  /// Create a new subject within a semester.
  Future<Subject?> createSubject(Subject subject) async {
    _setLoading(true);
    _clearError();

    try {
      final response = await SupabaseService.instance.db
          .from('subjects')
          .insert(_insertPayload(subject.toJson(), includeId: true))
          .select()
          .single();

      final newSubject = Subject.fromJson(response);
      _subjects = [
        ..._subjects.where((s) => s.id != newSubject.id),
        newSubject,
      ]..sort((a, b) {
          final order = a.displayOrder.compareTo(b.displayOrder);
          if (order != 0) return order;
          return a.title.compareTo(b.title);
        });
      notifyListeners();
      return newSubject;
    } catch (e) {
      _errorMessage = _describeFailure('Failed to create subject', e);
      debugPrint('Error creating subject: $e');
      notifyListeners();
      return null;
    } finally {
      _setLoading(false);
    }
  }

  /// Update an existing subject.
  Future<bool> updateSubject(Subject subject) async {
    _clearError();
    try {
      final response = await SupabaseService.instance.db
          .from('subjects')
          .update(_updatePayload(subject.toJson()))
          .eq('id', subject.id)
          .select()
          .single();

      final updated = Subject.fromJson(response);
      final index = _subjects.indexWhere((s) => s.id == updated.id);
      if (index != -1) {
        _subjects[index] = updated;
        _subjects.sort((a, b) {
          final order = a.displayOrder.compareTo(b.displayOrder);
          if (order != 0) return order;
          return a.title.compareTo(b.title);
        });
      }
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = _describeFailure('Failed to update subject', e);
      debugPrint('Error updating subject: $e');
      notifyListeners();
      return false;
    }
  }

  /// Delete an existing subject.
  Future<bool> deleteSubject(String id) async {
    _clearError();
    try {
      await SupabaseService.instance.db
          .from('subjects')
          .delete()
          .eq('id', id);

      _subjects.removeWhere((s) => s.id == id);
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = _describeFailure('Failed to delete subject', e);
      debugPrint('Error deleting subject: $e');
      notifyListeners();
      return false;
    }
  }

  /// Create a new chapter within a subject.
  Future<Chapter?> createChapter(Chapter chapter) async {
    _setLoading(true);
    _clearError();

    try {
      final response = await SupabaseService.instance.db
          .from('chapters')
          .insert(_insertPayload(chapter.toJson(), includeId: true))
          .select()
          .single();

      final newChapter = Chapter.fromJson(response);
      _chapters = [
        ..._chapters.where((c) => c.id != newChapter.id),
        newChapter,
      ]..sort((a, b) => a.chapterNumber.compareTo(b.chapterNumber));
      notifyListeners();
      return newChapter;
    } catch (e) {
      _errorMessage = _describeFailure('Failed to create chapter', e);
      debugPrint('Error creating chapter: $e');
      notifyListeners();
      return null;
    } finally {
      _setLoading(false);
    }
  }

  /// Update an existing chapter.
  Future<bool> updateChapter(Chapter chapter) async {
    _clearError();
    try {
      final response = await SupabaseService.instance.db
          .from('chapters')
          .update(_updatePayload(chapter.toJson()))
          .eq('id', chapter.id)
          .select()
          .single();

      final updated = Chapter.fromJson(response);
      final index = _chapters.indexWhere((c) => c.id == updated.id);
      if (index != -1) {
        _chapters[index] = updated;
        _chapters.sort((a, b) => a.chapterNumber.compareTo(b.chapterNumber));
      }
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = _describeFailure('Failed to update chapter', e);
      debugPrint('Error updating chapter: $e');
      notifyListeners();
      return false;
    }
  }

  /// Delete an existing chapter.
  Future<bool> deleteChapter(String id) async {
    _clearError();
    try {
      await SupabaseService.instance.db
          .from('chapters')
          .delete()
          .eq('id', id);

      _chapters.removeWhere((c) => c.id == id);
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = _describeFailure('Failed to delete chapter', e);
      debugPrint('Error deleting chapter: $e');
      notifyListeners();
      return false;
    }
  }

  /// Create a new lesson within a chapter.
  Future<Lesson?> createLesson(Lesson lesson) async {
    _setLoading(true);
    _clearError();

    try {
      final response = await SupabaseService.instance.db
          .from('lessons')
          .insert(_insertPayload(lesson.toJson(), includeId: true))
          .select()
          .single();

      final newLesson = Lesson.fromJson(response);
      _lessons = [
        ..._lessons.where((l) => l.id != newLesson.id),
        newLesson,
      ]..sort((a, b) => a.lessonNumber.compareTo(b.lessonNumber));
      notifyListeners();
      return newLesson;
    } catch (e) {
      _errorMessage = _describeFailure('Failed to create lesson', e);
      debugPrint('Error creating lesson: $e');
      notifyListeners();
      return null;
    } finally {
      _setLoading(false);
    }
  }

  /// Update an existing lesson.
  Future<bool> updateLesson(Lesson lesson) async {
    _clearError();
    try {
      final response = await SupabaseService.instance.db
          .from('lessons')
          .update(_updatePayload(lesson.toJson()))
          .eq('id', lesson.id)
          .select()
          .single();

      final updated = Lesson.fromJson(response);
      final index = _lessons.indexWhere((l) => l.id == updated.id);
      if (index != -1) {
        _lessons[index] = updated;
        _lessons.sort((a, b) => a.lessonNumber.compareTo(b.lessonNumber));
      }
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = _describeFailure('Failed to update lesson', e);
      debugPrint('Error updating lesson: $e');
      notifyListeners();
      return false;
    }
  }

  /// Delete an existing lesson.
  Future<bool> deleteLesson(String id) async {
    _clearError();
    try {
      await SupabaseService.instance.db
          .from('lessons')
          .delete()
          .eq('id', id);

      _lessons.removeWhere((l) => l.id == id);
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = _describeFailure('Failed to delete lesson', e);
      debugPrint('Error deleting lesson: $e');
      notifyListeners();
      return false;
    }
  }

  // ===== INTERNAL HELPERS =====

  Map<String, dynamic> _insertPayload(
    Map<String, dynamic> json, {
    required bool includeId,
  }) {
    final payload = Map<String, dynamic>.from(json)
      ..remove('created_at')
      ..remove('updated_at');
    if (!includeId) payload.remove('id');
    return payload;
  }

  Map<String, dynamic> _updatePayload(Map<String, dynamic> json) {
    return Map<String, dynamic>.from(json)
      ..remove('id')
      ..remove('created_at')
      ..remove('updated_at');
  }

  String _describeFailure(String fallback, Object error) {
    final text = error.toString();
    if (text.contains('duplicate key') || text.contains('23505')) {
      if (fallback.contains('semester')) {
        return 'A semester with that number already exists for this year.';
      }
      if (fallback.contains('chapter')) {
        return 'A chapter with that number already exists in this subject.';
      }
      if (fallback.contains('lesson')) {
        return 'A lesson with that number already exists in this chapter.';
      }
      if (fallback.contains('year')) {
        return 'An academic year with that number already exists.';
      }
      return '$fallback: this record already exists.';
    }
    if (text.contains('row-level security') ||
        text.contains('permission denied') ||
        text.contains('42501')) {
      return 'You do not have permission to change the curriculum.';
    }
    if (text.contains('violates check constraint') ||
        text.contains('23514')) {
      return '$fallback: one of the values is not allowed.';
    }
    return fallback;
  }

  /// Set the loading state and notify listeners.
  void _setLoading(bool loading) {
    _isLoading = loading;
    notifyListeners();
  }

  /// Clear the current error message.
  void _clearError() {
    _errorMessage = null;
  }
}
