import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';

/// Resource types for learning materials
enum ResourceType {
  pdf,
  lectureNotes,
  presentation,
  image,
  diagram,
  video,
  exercise,
  solution,
  codeExample,
  projectDocument;

  static ResourceType fromString(String value) {
    // The database stores snake_case enum values (e.g. lecture_notes).
    switch (value) {
      case 'lecture_notes':
        return ResourceType.lectureNotes;
      case 'code_example':
        return ResourceType.codeExample;
      case 'project_document':
        return ResourceType.projectDocument;
    }
    return ResourceType.values.firstWhere(
      (e) => e.name == value || e.value == value,
      orElse: () => ResourceType.pdf,
    );
  }

  /// Value stored in the Postgres `resource_type` enum.
  String get value {
    switch (this) {
      case ResourceType.lectureNotes:
        return 'lecture_notes';
      case ResourceType.codeExample:
        return 'code_example';
      case ResourceType.projectDocument:
        return 'project_document';
      case ResourceType.pdf:
      case ResourceType.presentation:
      case ResourceType.image:
      case ResourceType.diagram:
      case ResourceType.video:
      case ResourceType.exercise:
      case ResourceType.solution:
        return name;
    }
  }

  String get displayName {
    switch (this) {
      case ResourceType.pdf:
        return 'PDF Document';
      case ResourceType.lectureNotes:
        return 'Lecture Notes';
      case ResourceType.presentation:
        return 'Presentation';
      case ResourceType.image:
        return 'Image';
      case ResourceType.diagram:
        return 'Diagram';
      case ResourceType.video:
        return 'Video';
      case ResourceType.exercise:
        return 'Exercise';
      case ResourceType.solution:
        return 'Solution';
      case ResourceType.codeExample:
        return 'Code Example';
      case ResourceType.projectDocument:
        return 'Project Document';
    }
  }

  String get iconName {
    switch (this) {
      case ResourceType.pdf:
        return 'picture_as_pdf';
      case ResourceType.lectureNotes:
        return 'description';
      case ResourceType.presentation:
        return 'slideshow';
      case ResourceType.image:
      case ResourceType.diagram:
        return 'image';
      case ResourceType.video:
        return 'video_library';
      case ResourceType.exercise:
        return 'assignment';
      case ResourceType.solution:
        return 'check_circle';
      case ResourceType.codeExample:
        return 'code';
      case ResourceType.projectDocument:
        return 'folder';
    }
  }

  IconData get icon {
    switch (this) {
      case ResourceType.pdf:
        return Icons.picture_as_pdf;
      case ResourceType.lectureNotes:
        return Icons.description;
      case ResourceType.presentation:
        return Icons.slideshow;
      case ResourceType.image:
      case ResourceType.diagram:
        return Icons.image;
      case ResourceType.video:
        return Icons.video_library;
      case ResourceType.exercise:
        return Icons.assignment;
      case ResourceType.solution:
        return Icons.check_circle;
      case ResourceType.codeExample:
        return Icons.code;
      case ResourceType.projectDocument:
        return Icons.folder;
    }
  }
}

/// Learning Resource model
class Resource {
  final String id;
  final String? subjectId;
  final String? chapterId;
  final String? lessonId;
  final String uploadedBy;
  final String title;
  final String description;
  final ResourceType resourceType;
  final String filePath; // Supabase Storage path
  final int? fileSize;
  final String? mimeType;
  final int downloadCount;
  final bool isApproved;
  final bool isActive;
  final String? status;
  final String? uploaderName;
  final List<String> tags;
  final DateTime createdAt;
  final DateTime updatedAt;

  Resource({
    String? id,
    this.subjectId,
    this.chapterId,
    this.lessonId,
    required this.uploadedBy,
    required this.title,
    required this.description,
    required this.resourceType,
    required this.filePath,
    this.fileSize,
    this.mimeType,
    this.downloadCount = 0,
    this.isApproved = false,
    this.isActive = true,
    this.status = 'draft',
    this.uploaderName,
    this.tags = const [],
    DateTime? createdAt,
    DateTime? updatedAt,
  }) : id = id ?? const Uuid().v4(),
       createdAt = createdAt ?? DateTime.now(),
       updatedAt = updatedAt ?? DateTime.now();

  factory Resource.fromJson(Map<String, dynamic> json) {
    final profile = json['profiles'];
    String? uploaderName;
    if (profile is Map) {
      final fullName = (profile['full_name'] as String?)?.trim();
      final username = (profile['username'] as String?)?.trim();
      if (fullName != null && fullName.isNotEmpty) {
        uploaderName = fullName;
      } else if (username != null && username.isNotEmpty) {
        uploaderName = username;
      }
    }
    final uploaderFallback = (json['uploader_name'] as String?)?.trim();
    if ((uploaderName == null || uploaderName.isEmpty) &&
        uploaderFallback != null &&
        uploaderFallback.isNotEmpty) {
      uploaderName = uploaderFallback;
    }

    final isApproved = json['is_approved'] as bool? ?? false;
    final isActive = json['is_active'] as bool? ?? true;
    final explicitStatus = (json['status'] as String?)?.trim();
    final status = explicitStatus != null && explicitStatus.isNotEmpty
        ? explicitStatus
        : !isActive
        ? 'rejected'
        : isApproved
        ? 'approved'
        : 'pending';

    return Resource(
      id: json['id'] as String,
      subjectId: json['subject_id'] as String?,
      chapterId: json['chapter_id'] as String?,
      lessonId: json['lesson_id'] as String?,
      uploadedBy: json['uploaded_by'] as String,
      title: json['title'] as String,
      description: json['description'] as String? ?? '',
      resourceType: ResourceType.fromString(json['resource_type'] as String),
      filePath: json['file_path'] as String,
      fileSize: json['file_size'] as int?,
      mimeType: json['mime_type'] as String?,
      downloadCount: json['download_count'] as int? ?? 0,
      isApproved: isApproved,
      isActive: isActive,
      status: status,
      uploaderName: uploaderName,
      tags:
          (json['tags'] as List<dynamic>?)?.map((e) => e as String).toList() ??
          [],
      createdAt: DateTime.parse(json['created_at'] as String),
      updatedAt: DateTime.parse(json['updated_at'] as String),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'subject_id': subjectId,
      'chapter_id': chapterId,
      'lesson_id': lessonId,
      'uploaded_by': uploadedBy,
      'title': title,
      'description': description,
      'resource_type': resourceType.value,
      'file_path': filePath,
      'file_size': fileSize,
      'mime_type': mimeType,
      'download_count': downloadCount,
      'is_approved': isApproved,
      'is_active': isActive,
      'tags': tags,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
    };
  }

  Resource copyWith({
    String? id,
    String? subjectId,
    String? chapterId,
    String? lessonId,
    String? uploadedBy,
    String? title,
    String? description,
    ResourceType? resourceType,
    String? filePath,
    int? fileSize,
    String? mimeType,
    int? downloadCount,
    bool? isApproved,
    bool? isActive,
    String? status,
    String? uploaderName,
    List<String>? tags,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return Resource(
      id: id ?? this.id,
      subjectId: subjectId ?? this.subjectId,
      chapterId: chapterId ?? this.chapterId,
      lessonId: lessonId ?? this.lessonId,
      uploadedBy: uploadedBy ?? this.uploadedBy,
      title: title ?? this.title,
      description: description ?? this.description,
      resourceType: resourceType ?? this.resourceType,
      filePath: filePath ?? this.filePath,
      fileSize: fileSize ?? this.fileSize,
      mimeType: mimeType ?? this.mimeType,
      downloadCount: downloadCount ?? this.downloadCount,
      isApproved: isApproved ?? this.isApproved,
      isActive: isActive ?? this.isActive,
      status: status ?? this.status,
      uploaderName: uploaderName ?? this.uploaderName,
      tags: tags ?? this.tags,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? DateTime.now(),
    );
  }

  String get formattedFileSize {
    if (fileSize == null) return 'Unknown size';
    if (fileSize! < 1024) return '$fileSize B';
    if (fileSize! < 1024 * 1024)
      return '${(fileSize! / 1024).toStringAsFixed(1)} KB';
    if (fileSize! < 1024 * 1024 * 1024)
      return '${(fileSize! / (1024 * 1024)).toStringAsFixed(1)} MB';
    return '${(fileSize! / (1024 * 1024 * 1024)).toStringAsFixed(1)} GB';
  }
}
