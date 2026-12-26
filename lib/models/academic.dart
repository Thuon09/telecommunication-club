import 'dart:convert';

import 'package:uuid/uuid.dart';

/**
 * AcademicYear represents one of the 5 years in the Telecom Club curriculum.
 * Years 1-2 are Foundation Studies, Years 3-5 are Telecommunication & Network Engineering.
 *
 * Used to organize the learning hierarchy: Academic Year → Semester → Subject → Chapter → Lesson.
 */
class AcademicYear {
  /// Unique identifier for the academic year (UUID format)
  final String id;

  /// Year number (1-5), determines the curriculum level and complexity
  final int yearNumber;

  /// Human-readable title, e.g. "YEAR 1 – FOUNDATION STUDIES"
  final String title;

  /// Detailed description of the year's focus and learning outcomes
  final String description;

  /// Whether this year is currently active and visible to students
  final bool isActive;

  /// Display order for sorting years in UI (1, 2, 3, 4, 5)
  final int displayOrder;

  /// Timestamp when this record was created (for auditing/history)
  final DateTime createdAt;

  /// Timestamp when this record was last updated (auto-updated via trigger)
  final DateTime updatedAt;

  /// Creates a new AcademicYear instance
  ///
  /// [id] is auto-generated as a UUID if not provided.
  /// [createdAt] and [updatedAt] default to current time if not specified.
  AcademicYear({
    String? id,
    required this.yearNumber,
    required this.title,
    required this.description,
    this.isActive = true,
    this.displayOrder = 0,
    DateTime? createdAt,
    DateTime? updatedAt,
  })  : id = id ?? const Uuid().v4(),
        createdAt = createdAt ?? DateTime.now(),
        updatedAt = updatedAt ?? DateTime.now();

  /**
   * Creates an AcademicYear from a JSON map (typically from Supabase).
   *
   * Expected JSON fields:
   * - id: String (UUID)
   * - year_number: int (1-5)
   * - title: String (e.g. "YEAR 1 – FOUNDATION STUDIES")
   * - description: String (optional)
   * - is_active: bool (defaults to true)
   * - display_order: int (defaults to 0)
   * - created_at: String (ISO 8601 datetime)
   * - updated_at: String (ISO 8601 datetime)
   */
  factory AcademicYear.fromJson(Map<String, dynamic> json) {
    return AcademicYear(
      id: json['id'] as String,
      yearNumber: json['year_number'] as int,
      title: json['title'] as String,
      description: json['description'] as String? ?? '',
      isActive: json['is_active'] as bool? ?? true,
      displayOrder: json['display_order'] as int? ?? 0,
      createdAt: DateTime.parse(json['created_at'] as String),
      updatedAt: DateTime.parse(json['updated_at'] as String),
    );
  }

  /**
   * Converts this AcademicYear to a JSON map for Supabase storage.
   *
   * Output JSON contains all fields needed for database insertion/update.
   */
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'year_number': yearNumber,
      'title': title,
      'description': description,
      'is_active': isActive,
      'display_order': displayOrder,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
    };
  }

  /**
   * Creates a copy of this AcademicYear with updated fields.
   *
   * Only the fields provided will be updated; all others retain their current values.
   * Useful for UI edits where you want to change just the title or display order.
   */
  AcademicYear copyWith({
    String? id,
    int? yearNumber,
    String? title,
    String? description,
    bool? isActive,
    int? displayOrder,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return AcademicYear(
      id: id ?? this.id,
      yearNumber: yearNumber ?? this.yearNumber,
      title: title ?? this.title,
      description: description ?? this.description,
      isActive: isActive ?? this.isActive,
      displayOrder: displayOrder ?? this.displayOrder,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? DateTime.now(),
    );
  }
}

/**
 * Semester represents a semester within an Academic Year (Semester 1 or 2).
 *
 * Each Academic Year contains exactly Semester 1 and Semester 2,
 * forming the middle tier of the learning hierarchy.
 */
class Semester {
  /// Unique identifier for the semester (UUID format)
  final String id;

  /// Reference to the parent Academic Year ID
  final String academicYearId;

  /// Semester number (1 or 2) within the academic year
  final int semesterNumber;

  /// Human-readable title, e.g. "Semester 1"
  final String title;

  /// Description of the semester's focus or special topics
  final String description;

  /// Whether this semester is currently active and visible to students
  final bool isActive;

  /// Display order for sorting semesters within a year
  final int displayOrder;

  /// Timestamp when this record was created (for auditing/history)
  final DateTime createdAt;

  /// Timestamp when this record was last updated (auto-updated via trigger)
  final DateTime updatedAt;

  /// Creates a new Semester instance
  ///
  /// [academicYearId] links this semester to its parent year.
  /// [semesterNumber] must be 1 or 2.
  Semester({
    String? id,
    required this.academicYearId,
    required this.semesterNumber,
    required this.title,
    required this.description,
    this.isActive = true,
    this.displayOrder = 0,
    DateTime? createdAt,
    DateTime? updatedAt,
  })  : id = id ?? const Uuid().v4(),
        createdAt = createdAt ?? DateTime.now(),
        updatedAt = updatedAt ?? DateTime.now();

  /**
   * Creates a Semester from a JSON map (typically from Supabase).
   *
   * Expected JSON fields:
   * - id: String (UUID)
   * - academic_year_id: String (links to academic_years table)
   * - semester_number: int (1 or 2)
   * - title: String (e.g. "Semester 1")
   * - description: String (optional)
   * - is_active: bool (defaults to true)
   * - display_order: int (defaults to 0)
   * - created_at: String (ISO 8601 datetime)
   * - updated_at: String (ISO 8601 datetime)
   */
  factory Semester.fromJson(Map<String, dynamic> json) {
    return Semester(
      id: json['id'] as String,
      academicYearId: json['academic_year_id'] as String,
      semesterNumber: json['semester_number'] as int,
      title: json['title'] as String,
      description: json['description'] as String? ?? '',
      isActive: json['is_active'] as bool? ?? true,
      displayOrder: json['display_order'] as int? ?? 0,
      createdAt: DateTime.parse(json['created_at'] as String),
      updatedAt: DateTime.parse(json['updated_at'] as String),
    );
  }

  /**
   * Converts this Semester to a JSON map for Supabase storage.
   *
   * Output JSON contains all fields needed for database insertion/update,
   * including the academic_year_id foreign key.
   */
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'academic_year_id': academicYearId,
      'semester_number': semesterNumber,
      'title': title,
      'description': description,
      'is_active': isActive,
      'display_order': displayOrder,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
    };
  }

  /**
   * Creates a copy of this Semester with updated fields.
   *
   * Only the fields provided will be updated; all others retain their current values.
   */
  Semester copyWith({
    String? id,
    String? academicYearId,
    int? semesterNumber,
    String? title,
    String? description,
    bool? isActive,
    int? displayOrder,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return Semester(
      id: id ?? this.id,
      academicYearId: academicYearId ?? this.academicYearId,
      semesterNumber: semesterNumber ?? this.semesterNumber,
      title: title ?? this.title,
      description: description ?? this.description,
      isActive: isActive ?? this.isActive,
      displayOrder: displayOrder ?? this.displayOrder,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? DateTime.now(),
    );
  }
}

/**
 * Subject represents a course or topic within a Semester.
 *
 * Subjects are the individual students can study,
 * e.g., "Engineering Mathematics I", "Introduction to Computer Networks".
 * Each subject belongs to exactly one semester.
 */
class Subject {
  /// Unique identifier for the subject (UUID format)
  final String id;

  /// Reference to the parent Semester ID
  final String semesterId;

  /// Subject code, e.g., "MATH101" or null if no code assigned
  final String? code;

  /// Human-readable subject title, e.g., "Engineering Mathematics I"
  final String title;

  /// Description of what the subject covers and learning outcomes
  final String description;

  /// Name of the professor/lecturer teaching this subject (editable in the
  /// Supabase `subjects` table, no code change needed).
  final String? professorName;

  /// List of learning objectives for this subject
  final List<String> learningObjectives;

  /// Optional icon name from Icons class for UI display
  final String? icon;

  /// Optional image URL for subject banner/thumbnail
  final String? imageUrl;

  /// Whether this subject is currently active and visible to students
  final bool isActive;

  /// Display order for sorting subjects within a semester
  final int displayOrder;

  /// Timestamp when this record was created (for auditing/history)
  final DateTime createdAt;

  /// Timestamp when this record was last updated (auto-updated via trigger)
  final DateTime updatedAt;

  /// Creates a new Subject instance
  ///
  /// [semesterId] links this subject to its parent semester.
  /// [learningObjectives] defaults to an empty list if not provided.
  Subject({
    String? id,
    required this.semesterId,
    this.code,
    required this.title,
    required this.description,
    this.professorName,
    this.learningObjectives = const [],
    this.icon,
    this.imageUrl,
    this.isActive = true,
    this.displayOrder = 0,
    DateTime? createdAt,
    DateTime? updatedAt,
  })  : id = id ?? const Uuid().v4(),
        createdAt = createdAt ?? DateTime.now(),
        updatedAt = updatedAt ?? DateTime.now();

  /**
   * Creates a Subject from a JSON map (typically from Supabase).
   *
   * Expected JSON fields:
   * - id: String (UUID)
   * - semester_id: String (links to semesters table - foreign key)
   * - code: String? (optional subject code)
   * - title: String (e.g. "Engineering Mathematics I")
   * - description: String (optional)
   * - learning_objectives: List<String> (optional, defaults to [])
   * - icon: String? (optional, e.g. "Icons.remove_red_eye")
   * - image_url: String? (optional)
   * - is_active: bool (defaults to true)
   * - display_order: int (defaults to 0)
   * - created_at/updated_at: ISO 8601 strings
   */
  factory Subject.fromJson(Map<String, dynamic> json) {
    return Subject(
      id: json['id'] as String,
      semesterId: json['semester_id'] as String,
      code: json['code'] as String?,
      title: json['title'] as String,
      description: json['description'] as String? ?? '',
      professorName: json['professor_name'] as String?,
      learningObjectives: (json['learning_objectives'] as List<dynamic>?)
          ?.map((e) => e as String)
          .toList() ??
          [],
      icon: json['icon'] as String?,
      imageUrl: json['image_url'] as String?,
      isActive: json['is_active'] as bool? ?? true,
      displayOrder: json['display_order'] as int? ?? 0,
      createdAt: DateTime.parse(json['created_at'] as String),
      updatedAt: DateTime.parse(json['updated_at'] as String),
    );
  }

  /**
   * Converts this Subject to a JSON map for Supabase storage.
   *
   * Output JSON contains all fields needed for database insertion/update,
   * including the semester_id foreign key.
   */
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'semester_id': semesterId,
      'code': code,
      'title': title,
      'description': description,
      'professor_name': professorName,
      'learning_objectives': learningObjectives,
      'icon': icon,
      'image_url': imageUrl,
      'is_active': isActive,
      'display_order': displayOrder,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
    };
  }

  /**
   * Creates a copy of this Subject with updated fields.
   *
   * Only the fields provided will be updated; all others retain their current values.
   * Useful for updating just the title or learning objectives without affecting other fields.
   */
  Subject copyWith({
    String? id,
    String? semesterId,
    String? code,
    String? title,
    String? description,
    String? professorName,
    List<String>? learningObjectives,
    String? icon,
    String? imageUrl,
    bool? isActive,
    int? displayOrder,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return Subject(
      id: id ?? this.id,
      semesterId: semesterId ?? this.semesterId,
      code: code ?? this.code,
      title: title ?? this.title,
      description: description ?? this.description,
      professorName: professorName ?? this.professorName,
      learningObjectives: learningObjectives ?? this.learningObjectives,
      icon: icon ?? this.icon,
      imageUrl: imageUrl ?? this.imageUrl,
      isActive: isActive ?? this.isActive,
      displayOrder: displayOrder ?? this.displayOrder,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? DateTime.now(),
    );
  }
}

/// A subject together with the year and semester it belongs to.
/// Used by the public course catalogue and the home page so they show the
/// real curriculum rows from Supabase (with `semesters` and `academic_years`
/// embedded in the query).
class SubjectListing {
  final Subject subject;
  final int yearNumber;
  final String yearTitle;
  final int semesterNumber;
  final String semesterTitle;

  const SubjectListing({
    required this.subject,
    required this.yearNumber,
    required this.yearTitle,
    required this.semesterNumber,
    required this.semesterTitle,
  });

  factory SubjectListing.fromJson(Map<String, dynamic> json) {
    final semester = json['semesters'] as Map<String, dynamic>?;
    final year = semester?['academic_years'] as Map<String, dynamic>?;
    final yearNumber = year?['year_number'] as int? ?? 0;
    final semesterNumber = semester?['semester_number'] as int? ?? 0;
    return SubjectListing(
      subject: Subject.fromJson(json),
      yearNumber: yearNumber,
      yearTitle: year?['title'] as String? ?? 'Year $yearNumber',
      semesterNumber: semesterNumber,
      semesterTitle:
          semester?['title'] as String? ?? 'Semester $semesterNumber',
    );
  }
}

/**
 * Chapter represents a major section within a Subject.
 *
 * Chapters break down a subject into manageable units,
 * each containing multiple lessons.
 * Example: In "Introduction to Computer Networks", chapters might be:
 * - Network Fundamentals
 * - OSI Model
 * - TCP/IP Suite
 */
class Chapter {
  /// Unique identifier for the chapter (UUID format)
  final String id;

  /// Reference to the parent Subject ID
  final String subjectId;

  /// Chapter number within the subject (1, 2, 3, etc.)
  final int chapterNumber;

  /// Human-readable chapter title, e.g., "Network Fundamentals"
  final String title;

  /// Description of what this chapter covers
  final String description;

  /// List of learning objectives for this chapter
  final List<String> learningObjectives;

  /// Whether this chapter is currently active and visible to students
  final bool isActive;

  /// Display order for sorting chapters within a subject
  final int displayOrder;

  /// Timestamp when this record was created (for auditing/history)
  final DateTime createdAt;

  /// Timestamp when this record was last updated (auto-updated via trigger)
  final DateTime updatedAt;

  /// Creates a new Chapter instance
  ///
  /// [subjectId] links this chapter to its parent subject.
  /// [chapterNumber] determines the order within the subject.
  Chapter({
    String? id,
    required this.subjectId,
    required this.chapterNumber,
    required this.title,
    required this.description,
    this.learningObjectives = const [],
    this.isActive = true,
    this.displayOrder = 0,
    DateTime? createdAt,
    DateTime? updatedAt,
  })  : id = id ?? const Uuid().v4(),
        createdAt = createdAt ?? DateTime.now(),
        updatedAt = updatedAt ?? DateTime.now();

  /**
   * Creates a Chapter from a JSON map (typically from Supabase).
   *
   * Expected JSON fields:
   * - id: String (UUID)
   * - subject_id: String (links to subjects table - foreign key)
   * - chapter_number: int (sequential within subject)
   * - title: String (e.g. "Network Fundamentals")
   * - description: String (optional)
   * - learning_objectives: List<String> (optional, defaults to [])
   * - is_active: bool (defaults to true)
   * - display_order: int (defaults to 0)
   * - created_at/updated_at: ISO 8601 strings
   */
  factory Chapter.fromJson(Map<String, dynamic> json) {
    return Chapter(
      id: json['id'] as String,
      subjectId: json['subject_id'] as String,
      chapterNumber: json['chapter_number'] as int,
      title: json['title'] as String,
      description: json['description'] as String? ?? '',
      learningObjectives: (json['learning_objectives'] as List<dynamic>?)
          ?.map((e) => e as String)
          .toList() ??
          [],
      isActive: json['is_active'] as bool? ?? true,
      displayOrder: json['display_order'] as int? ?? 0,
      createdAt: DateTime.parse(json['created_at'] as String),
      updatedAt: DateTime.parse(json['updated_at'] as String),
    );
  }

  /**
   * Converts this Chapter to a JSON map for Supabase storage.
   *
   * Output JSON contains all fields needed for database insertion/update,
   * including the subject_id foreign key.
   */
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'subject_id': subjectId,
      'chapter_number': chapterNumber,
      'title': title,
      'description': description,
      'learning_objectives': learningObjectives,
      'is_active': isActive,
      'display_order': displayOrder,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
    };
  }

  /**
   * Creates a copy of this Chapter with updated fields.
   *
   * Only the fields provided will be updated; all others retain their current values.
   */
  Chapter copyWith({
    String? id,
    String? subjectId,
    int? chapterNumber,
    String? title,
    String? description,
    List<String>? learningObjectives,
    bool? isActive,
    int? displayOrder,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return Chapter(
      id: id ?? this.id,
      subjectId: subjectId ?? this.subjectId,
      chapterNumber: chapterNumber ?? this.chapterNumber,
      title: title ?? this.title,
      description: description ?? this.description,
      learningObjectives: learningObjectives ?? this.learningObjectives,
      isActive: isActive ?? this.isActive,
      displayOrder: displayOrder ?? this.displayOrder,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? DateTime.now(),
    );
  }
}

/**
 * Lesson represents a single learning unit within a Chapter.
 *
 * Lessons are the smallest learning granularity, containing
 * the actual content students interact with.
 * Each lesson belongs to exactly one chapter.
 */
class Lesson {
  /// Unique identifier for the lesson (UUID format)
  final String id;

  /// Reference to the parent Chapter ID
  final String chapterId;

  /// Lesson number within the chapter (1, 2, 3, etc.)
  final int lessonNumber;

  /// Lesson title, e.g., "Introduction to Network Topologies"
  final String title;

  /// Brief introduction to the lesson concept
  final String introduction;

  /// Main content in markdown or rich text format
  final String content;

  /// Array of image URLs used in the lesson
  final List<String> images;

  /// Array of LaTeX equations for mathematical explanations
  final List<String> equations;

  /// Array of code examples, each with language and code string
  final List<Map<String, String>> codeExamples;

  /// Array of video URLs for supplementary learning
  final List<String> videoUrls;

  /// Practice exercises or assignments for the lesson
  final String practiceExercises;

  /// Reference list or further reading
  final List<String> references;

  /// Estimated time to complete the lesson in minutes (optional)
  final int? estimatedDurationMinutes;

  /// Whether this lesson is currently active and visible to students
  final bool isActive;

  /// Display order for sorting lessons within a chapter
  final int displayOrder;

  /// Timestamp when this record was created (for auditing/history)
  final DateTime createdAt;

  /// Timestamp when this record was last updated (auto-updated via trigger)
  final DateTime updatedAt;

  /// The database stores `code_examples` as TEXT[]. Accept both JSON-encoded
  /// strings and plain code snippets (legacy/manual rows).
  static List<Map<String, String>> _parseCodeExamples(dynamic raw) {
    if (raw is! List) return [];
    final examples = <Map<String, String>>[];
    for (final item in raw) {
      if (item is Map) {
        examples.add(Map<String, String>.from(item));
      } else if (item is String && item.trim().isNotEmpty) {
        try {
          final decoded = jsonDecode(item);
          if (decoded is Map) {
            examples.add(Map<String, String>.from(decoded));
            continue;
          }
        } catch (_) {
          // Not JSON — fall through and keep it as a plain text snippet.
        }
        examples.add({'language': 'text', 'code': item});
      }
    }
    return examples;
  }

  /// Creates a new Lesson instance
  ///
  /// [chapterId] links this lesson to its parent chapter.
  /// [learningObjectives] defaults to empty lists if not provided.
  Lesson({
    String? id,
    required this.chapterId,
    required this.lessonNumber,
    required this.title,
    required this.introduction,
    required this.content,
    this.images = const [],
    this.equations = const [],
    this.codeExamples = const [],
    this.videoUrls = const [],
    this.practiceExercises = '',
    this.references = const [],
    this.estimatedDurationMinutes,
    this.isActive = true,
    this.displayOrder = 0,
    DateTime? createdAt,
    DateTime? updatedAt,
  })  : id = id ?? const Uuid().v4(),
        createdAt = createdAt ?? DateTime.now(),
        updatedAt = updatedAt ?? DateTime.now();

  /**
   * Creates a Lesson from a JSON map (typically from Supabase).
   *
   * Expected JSON fields:
   * - id: String (UUID)
   * - chapter_id: String (links to chapters table - foreign key)
   * - lesson_number: int (sequential within chapter)
   * - title: String (e.g. "Introduction to Network Topologies")
   * - introduction: String (optional)
   * - content: String (markdown/rich text content)
   * - images: List<String> (optional, defaults to [])
   * - equations: List<String> (optional, LaTeX format)
   * - code_examples: List<Map<String, String>> (optional, defaults to [])
   * - video_urls: List<String> (optional, defaults to [])
   * - practice_exercises: String (optional, defaults to '')
   * - references: List<String> (optional, defaults to [])
   * - estimated_duration_minutes: int? (optional)
   * - is_active: bool (defaults to true)
   * - display_order: int (defaults to 0)
   * - created_at/updated_at: ISO 8601 strings
   */
  factory Lesson.fromJson(Map<String, dynamic> json) {
    return Lesson(
      id: json['id'] as String,
      chapterId: json['chapter_id'] as String,
      lessonNumber: json['lesson_number'] as int,
      title: json['title'] as String,
      introduction: json['introduction'] as String? ?? '',
      content: json['content'] as String? ?? '',
      images: (json['images'] as List<dynamic>?)
          ?.map((e) => e as String)
          .toList() ??
          [],
      equations: (json['equations'] as List<dynamic>?)
          ?.map((e) => e as String)
          .toList() ??
          [],
      codeExamples: _parseCodeExamples(json['code_examples']),
      videoUrls: (json['video_urls'] as List<dynamic>?)
          ?.map((e) => e as String)
          .toList() ??
          [],
      practiceExercises: json['practice_exercises'] as String? ?? '',
      references: (json['references'] as List<dynamic>?)
          ?.map((e) => e as String)
          .toList() ??
          [],
      estimatedDurationMinutes: json['estimated_duration_minutes'] as int?,
      isActive: json['is_active'] as bool? ?? true,
      displayOrder: json['display_order'] as int? ?? 0,
      createdAt: DateTime.parse(json['created_at'] as String),
      updatedAt: DateTime.parse(json['updated_at'] as String),
    );
  }

  /**
   * Converts this Lesson to a JSON map for Supabase storage.
   *
   * Output JSON contains all fields needed for database insertion/update,
   * including the chapter_id foreign key.
   *
   * Note: Lists (images, equations, codeExamples, videoUrls, references)
   * are stored as JSON arrays which Supabase PostgreSQL handles natively.
   */
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'chapter_id': chapterId,
      'lesson_number': lessonNumber,
      'title': title,
      'introduction': introduction,
      'content': content,
      'images': images,
      'equations': equations,
      // The database column is TEXT[], so each example is stored as JSON text.
      'code_examples': codeExamples.map(jsonEncode).toList(),
      'video_urls': videoUrls,
      'practice_exercises': practiceExercises,
      'references': references,
      'estimated_duration_minutes': estimatedDurationMinutes,
      'is_active': isActive,
      'display_order': displayOrder,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
    };
  }

  /**
   * Creates a copy of this Lesson with updated fields.
   *
   * Only the fields provided will be updated; all others retain their current values.
   * Useful for updating just the content or video URLs without recreating the lesson.
   */
  Lesson copyWith({
    String? id,
    String? chapterId,
    int? lessonNumber,
    String? title,
    String? introduction,
    String? content,
    List<String>? images,
    List<String>? equations,
    List<Map<String, String>>? codeExamples,
    List<String>? videoUrls,
    String? practiceExercises,
    List<String>? references,
    int? estimatedDurationMinutes,
    bool? isActive,
    int? displayOrder,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return Lesson(
      id: id ?? this.id,
      chapterId: chapterId ?? this.chapterId,
      lessonNumber: lessonNumber ?? this.lessonNumber,
      title: title ?? this.title,
      introduction: introduction ?? this.introduction,
      content: content ?? this.content,
      images: images ?? this.images,
      equations: equations ?? this.equations,
      codeExamples: codeExamples ?? this.codeExamples,
      videoUrls: videoUrls ?? this.videoUrls,
      practiceExercises: practiceExercises ?? this.practiceExercises,
      references: references ?? this.references,
      estimatedDurationMinutes: estimatedDurationMinutes ?? this.estimatedDurationMinutes,
      isActive: isActive ?? this.isActive,
      displayOrder: displayOrder ?? this.displayOrder,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? DateTime.now(),
    );
  }
}

/// Full curriculum tree used by the admin dashboard. Each node embeds the
/// children returned by the nested Supabase query, sorted for display.
class CurriculumYear {
  final AcademicYear year;
  final List<CurriculumSemester> semesters;

  const CurriculumYear({required this.year, required this.semesters});

  factory CurriculumYear.fromJson(Map<String, dynamic> json) {
    final raw = (json['semesters'] as List?) ?? const [];
    final semesters = raw
        .whereType<Map>()
        .map(
          (item) =>
              CurriculumSemester.fromJson(Map<String, dynamic>.from(item)),
        )
        .toList()
      ..sort((a, b) {
        final number = a.semester.semesterNumber.compareTo(
          b.semester.semesterNumber,
        );
        if (number != 0) return number;
        return a.semester.displayOrder.compareTo(b.semester.displayOrder);
      });
    return CurriculumYear(
      year: AcademicYear.fromJson(json),
      semesters: semesters,
    );
  }
}

class CurriculumSemester {
  final Semester semester;
  final List<CurriculumSubject> subjects;

  const CurriculumSemester({required this.semester, required this.subjects});

  factory CurriculumSemester.fromJson(Map<String, dynamic> json) {
    final raw = (json['subjects'] as List?) ?? const [];
    final subjects = raw
        .whereType<Map>()
        .map(
          (item) => CurriculumSubject.fromJson(Map<String, dynamic>.from(item)),
        )
        .toList()
      ..sort((a, b) {
        final order = a.subject.displayOrder.compareTo(
          b.subject.displayOrder,
        );
        if (order != 0) return order;
        return a.subject.title.toLowerCase().compareTo(
          b.subject.title.toLowerCase(),
        );
      });
    return CurriculumSemester(
      semester: Semester.fromJson(json),
      subjects: subjects,
    );
  }
}

class CurriculumSubject {
  final Subject subject;
  final List<CurriculumChapter> chapters;

  const CurriculumSubject({required this.subject, required this.chapters});

  factory CurriculumSubject.fromJson(Map<String, dynamic> json) {
    final raw = (json['chapters'] as List?) ?? const [];
    final chapters = raw
        .whereType<Map>()
        .map(
          (item) => CurriculumChapter.fromJson(Map<String, dynamic>.from(item)),
        )
        .toList()
      ..sort((a, b) {
        final number = a.chapter.chapterNumber.compareTo(
          b.chapter.chapterNumber,
        );
        if (number != 0) return number;
        return a.chapter.displayOrder.compareTo(b.chapter.displayOrder);
      });
    return CurriculumSubject(
      subject: Subject.fromJson(json),
      chapters: chapters,
    );
  }
}

class CurriculumChapter {
  final Chapter chapter;
  final List<Lesson> lessons;

  const CurriculumChapter({required this.chapter, required this.lessons});

  factory CurriculumChapter.fromJson(Map<String, dynamic> json) {
    final raw = (json['lessons'] as List?) ?? const [];
    final lessons = raw
        .whereType<Map>()
        .map((item) => Lesson.fromJson(Map<String, dynamic>.from(item)))
        .toList()
      ..sort((a, b) {
        final number = a.lessonNumber.compareTo(b.lessonNumber);
        if (number != 0) return number;
        return a.displayOrder.compareTo(b.displayOrder);
      });
    return CurriculumChapter(
      chapter: Chapter.fromJson(json),
      lessons: lessons,
    );
  }
}