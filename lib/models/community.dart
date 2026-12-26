import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';

/// Post categories matching the requirements
enum PostCategory {
  telecommunications('telecommunications'),
  computerNetworking('computer_networking'),
  wirelessCommunication('wireless_communication'),
  satelliteCommunication('satellite_communication'),
  opticalCommunication('optical_communication'),
  electronics('electronics'),
  programming('programming'),
  mathematics('mathematics'),
  physics('physics'),
  iot('iot'),
  engineeringProjects('engineering_projects'),
  careerInternship('career_internship');

  const PostCategory(this.value);

  /// Value stored in the Postgres `post_category` enum (snake_case).
  final String value;

  static PostCategory fromString(String value) {
    return PostCategory.values.firstWhere(
      (e) => e.value == value || e.name == value,
      orElse: () => PostCategory.telecommunications,
    );
  }

  String get displayName {
    switch (this) {
      case PostCategory.telecommunications:
        return 'Telecommunications';
      case PostCategory.computerNetworking:
        return 'Computer Networking';
      case PostCategory.wirelessCommunication:
        return 'Wireless Communication';
      case PostCategory.satelliteCommunication:
        return 'Satellite Communication';
      case PostCategory.opticalCommunication:
        return 'Optical Communication';
      case PostCategory.electronics:
        return 'Electronics';
      case PostCategory.programming:
        return 'Programming';
      case PostCategory.mathematics:
        return 'Mathematics';
      case PostCategory.physics:
        return 'Physics';
      case PostCategory.iot:
        return 'IoT';
      case PostCategory.engineeringProjects:
        return 'Engineering Projects';
      case PostCategory.careerInternship:
        return 'Career & Internship';
    }
  }

  IconData get icon {
    switch (this) {
      case PostCategory.telecommunications:
        return Icons.signal_cellular_alt;
      case PostCategory.computerNetworking:
        return Icons.router;
      case PostCategory.wirelessCommunication:
        return Icons.wifi;
      case PostCategory.satelliteCommunication:
        return Icons.satellite;
      case PostCategory.opticalCommunication:
        return Icons.cable;
      case PostCategory.electronics:
        return Icons.electrical_services;
      case PostCategory.programming:
        return Icons.code;
      case PostCategory.mathematics:
        return Icons.functions;
      case PostCategory.physics:
        return Icons.science;
      case PostCategory.iot:
        return Icons.developer_board;
      case PostCategory.engineeringProjects:
        return Icons.engineering;
      case PostCategory.careerInternship:
        return Icons.work;
    }
  }
}

/// Community Post model
class Post {
  final String id;
  final String authorId;
  final String title;
  final String content;
  final PostCategory category;
  final List<String> images;
  final List<String> attachments;
  final bool isPublished;
  final bool isPinned;
  final int viewCount;
  final DateTime createdAt;
  final DateTime updatedAt;

  // Populated from joins
  String? authorName;
  String? authorAvatarUrl;
  int? likeCount;
  int? commentCount;
  bool? isLikedByCurrentUser;
  bool? isBookmarkedByCurrentUser;

  Post({
    String? id,
    required this.authorId,
    required this.title,
    required this.content,
    required this.category,
    this.images = const [],
    this.attachments = const [],
    this.isPublished = true,
    this.isPinned = false,
    this.viewCount = 0,
    DateTime? createdAt,
    DateTime? updatedAt,
  })  : id = id ?? const Uuid().v4(),
        createdAt = createdAt ?? DateTime.now(),
        updatedAt = updatedAt ?? DateTime.now();

  factory Post.fromJson(Map<String, dynamic> json) {
    return Post(
      id: json['id'] as String,
      authorId: json['author_id'] as String,
      title: json['title'] as String,
      content: json['content'] as String,
      category: PostCategory.fromString(json['category'] as String),
      images: (json['images'] as List<dynamic>?)
              ?.map((e) => e as String)
              .toList() ??
          [],
      attachments: (json['attachments'] as List<dynamic>?)
              ?.map((e) => e as String)
              .toList() ??
          [],
      isPublished: json['is_published'] as bool? ?? true,
      isPinned: json['is_pinned'] as bool? ?? false,
      viewCount: json['view_count'] as int? ?? 0,
      createdAt: DateTime.parse(json['created_at'] as String),
      updatedAt: DateTime.parse(json['updated_at'] as String),
    )..authorName = json['author_name'] as String?
      ..authorAvatarUrl = json['author_avatar_url'] as String?
      ..likeCount = json['like_count'] as int?
      ..commentCount = json['comment_count'] as int?
      ..isLikedByCurrentUser = json['is_liked_by_current_user'] as bool?
      ..isBookmarkedByCurrentUser = json['is_bookmarked_by_current_user'] as bool?;
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'author_id': authorId,
      'title': title,
      'content': content,
      'category': category.value,
      'images': images,
      'attachments': attachments,
      'is_published': isPublished,
      'is_pinned': isPinned,
      'view_count': viewCount,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
    };
  }

  Post copyWith({
    String? id,
    String? authorId,
    String? title,
    String? content,
    PostCategory? category,
    List<String>? images,
    List<String>? attachments,
    bool? isPublished,
    bool? isPinned,
    int? viewCount,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return Post(
      id: id ?? this.id,
      authorId: authorId ?? this.authorId,
      title: title ?? this.title,
      content: content ?? this.content,
      category: category ?? this.category,
      images: images ?? this.images,
      attachments: attachments ?? this.attachments,
      isPublished: isPublished ?? this.isPublished,
      isPinned: isPinned ?? this.isPinned,
      viewCount: viewCount ?? this.viewCount,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? DateTime.now(),
    );
  }
}

/// Comment model (can belong to either a post or an article)
class Comment {
  final String id;
  final String? postId;
  final String? articleId;
  final String authorId;
  final String? parentId;
  final String content;
  final bool isEdited;
  final DateTime createdAt;
  final DateTime updatedAt;

  // Populated from joins
  String? authorName;
  String? authorAvatarUrl;
  int? likeCount;
  bool? isLikedByCurrentUser;
  List<Comment>? replies;

  Comment({
    String? id,
    this.postId,
    this.articleId,
    required this.authorId,
    this.parentId,
    required this.content,
    this.isEdited = false,
    DateTime? createdAt,
    DateTime? updatedAt,
  })  : assert(postId != null || articleId != null,
            'A comment must belong to a post or an article'),
        id = id ?? const Uuid().v4(),
        createdAt = createdAt ?? DateTime.now(),
        updatedAt = updatedAt ?? DateTime.now();

  factory Comment.fromJson(Map<String, dynamic> json) {
    return Comment(
      id: json['id'] as String,
      postId: json['post_id'] as String?,
      articleId: json['article_id'] as String?,
      authorId: json['author_id'] as String,
      parentId: json['parent_id'] as String?,
      content: json['content'] as String,
      isEdited: json['is_edited'] as bool? ?? false,
      createdAt: DateTime.parse(json['created_at'] as String),
      updatedAt: DateTime.parse(json['updated_at'] as String),
    )..authorName = json['author_name'] as String?
      ..authorAvatarUrl = json['author_avatar_url'] as String?
      ..likeCount = json['like_count'] as int?
      ..isLikedByCurrentUser = json['is_liked_by_current_user'] as bool?;
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'post_id': postId,
      'article_id': articleId,
      'author_id': authorId,
      'parent_id': parentId,
      'content': content,
      'is_edited': isEdited,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
    };
  }

  Comment copyWith({
    String? id,
    String? postId,
    String? articleId,
    String? authorId,
    String? parentId,
    String? content,
    bool? isEdited,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return Comment(
      id: id ?? this.id,
      postId: postId ?? this.postId,
      articleId: articleId ?? this.articleId,
      authorId: authorId ?? this.authorId,
      parentId: parentId ?? this.parentId,
      content: content ?? this.content,
      isEdited: isEdited ?? this.isEdited,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? DateTime.now(),
    );
  }
}

/// A file attached to an article. `url` is the public storage URL and `path`
/// is the object path inside the `article-attachments` bucket (used when the
/// article is deleted so its files can be cleaned up).
class ArticleAttachment {
  final String name;
  final String url;
  final String? path;
  final int? size;
  final String? mimeType;

  const ArticleAttachment({
    required this.name,
    required this.url,
    this.path,
    this.size,
    this.mimeType,
  });

  factory ArticleAttachment.fromJson(Map<String, dynamic> json) {
    return ArticleAttachment(
      name: json['name'] as String? ?? 'Attachment',
      url: json['url'] as String? ?? '',
      path: json['path'] as String?,
      size: (json['size'] as num?)?.toInt(),
      mimeType: (json['mime_type'] ?? json['mimeType']) as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'name': name,
      'url': url,
      'path': path,
      'size': size,
      'mime_type': mimeType,
    };
  }

  String get extension {
    final dot = name.lastIndexOf('.');
    if (dot == -1 || dot == name.length - 1) return '';
    return name.substring(dot + 1).toLowerCase();
  }

  String get formattedSize {
    final bytes = size;
    if (bytes == null || bytes <= 0) return '';
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) {
      return '${(bytes / 1024).toStringAsFixed(1)} KB';
    }
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }
}

/// Technical Article model
class Article {
  final String id;
  final String authorId;
  final String title;
  final String slug;
  final String content;
  final String? coverImageUrl;
  final PostCategory category;
  final bool isPublished;
  final DateTime? publishedAt;
  final int viewCount;
  final int? readingTimeMinutes;
  final List<ArticleAttachment> attachments;
  final DateTime createdAt;
  final DateTime updatedAt;

  // Populated from joins
  String? authorName;
  String? authorAvatarUrl;
  int? likeCount;
  int? commentCount;
  double? averageRating;
  int? ratingCount;
  bool? isLikedByCurrentUser;
  bool? isBookmarkedByCurrentUser;
  bool? isRatedByCurrentUser;
  int? currentUserRating;

  Article({
    String? id,
    required this.authorId,
    required this.title,
    required this.slug,
    required this.content,
    this.coverImageUrl,
    required this.category,
    this.isPublished = false,
    this.publishedAt,
    this.viewCount = 0,
    this.readingTimeMinutes,
    this.attachments = const [],
    DateTime? createdAt,
    DateTime? updatedAt,
  })  : id = id ?? const Uuid().v4(),
        createdAt = createdAt ?? DateTime.now(),
        updatedAt = updatedAt ?? DateTime.now();

  factory Article.fromJson(Map<String, dynamic> json) {
    final rawAttachments = json['attachments'];
    return Article(
      id: json['id'] as String,
      authorId: json['author_id'] as String,
      title: json['title'] as String,
      slug: json['slug'] as String,
      content: json['content'] as String,
      coverImageUrl: json['cover_image_url'] as String?,
      category: PostCategory.fromString(json['category'] as String),
      isPublished: json['is_published'] as bool? ?? false,
      publishedAt: json['published_at'] != null
          ? DateTime.parse(json['published_at'] as String)
          : null,
      viewCount: json['view_count'] as int? ?? 0,
      readingTimeMinutes: json['reading_time_minutes'] as int?,
      attachments: rawAttachments is List
          ? rawAttachments
              .whereType<Map>()
              .map(
                (item) => ArticleAttachment.fromJson(
                  Map<String, dynamic>.from(item),
                ),
              )
              .toList()
          : const [],
      createdAt: DateTime.parse(json['created_at'] as String),
      updatedAt: DateTime.parse(json['updated_at'] as String),
    )..authorName = json['author_name'] as String?
      ..authorAvatarUrl = json['author_avatar_url'] as String?
      ..likeCount = json['like_count'] as int?
      ..commentCount = json['comment_count'] as int?
      ..averageRating = (json['average_rating'] as num?)?.toDouble()
      ..ratingCount = json['rating_count'] as int?
      ..isLikedByCurrentUser = json['is_liked_by_current_user'] as bool?
      ..isBookmarkedByCurrentUser = json['is_bookmarked_by_current_user'] as bool?
      ..isRatedByCurrentUser = json['is_rated_by_current_user'] as bool?
      ..currentUserRating = json['current_user_rating'] as int?;
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'author_id': authorId,
      'title': title,
      'slug': slug,
      'content': content,
      'cover_image_url': coverImageUrl,
      'category': category.value,
      'is_published': isPublished,
      'published_at': publishedAt?.toIso8601String(),
      'view_count': viewCount,
      'reading_time_minutes': readingTimeMinutes,
      'attachments': attachments.map((a) => a.toJson()).toList(),
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
    };
  }

  Article copyWith({
    String? id,
    String? authorId,
    String? title,
    String? slug,
    String? content,
    String? coverImageUrl,
    bool clearCoverImage = false,
    PostCategory? category,
    bool? isPublished,
    DateTime? publishedAt,
    int? viewCount,
    int? readingTimeMinutes,
    List<ArticleAttachment>? attachments,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return Article(
      id: id ?? this.id,
      authorId: authorId ?? this.authorId,
      title: title ?? this.title,
      slug: slug ?? this.slug,
      content: content ?? this.content,
      coverImageUrl:
          clearCoverImage ? null : (coverImageUrl ?? this.coverImageUrl),
      category: category ?? this.category,
      isPublished: isPublished ?? this.isPublished,
      publishedAt: publishedAt ?? this.publishedAt,
      viewCount: viewCount ?? this.viewCount,
      readingTimeMinutes: readingTimeMinutes ?? this.readingTimeMinutes,
      attachments: attachments ?? this.attachments,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? DateTime.now(),
    );
  }
}

/// Rating model for articles
class Rating {
  final String id;
  final String userId;
  final String articleId;
  final int rating; // 1-5
  final String? review;
  final DateTime createdAt;
  final DateTime updatedAt;

  Rating({
    String? id,
    required this.userId,
    required this.articleId,
    required this.rating,
    this.review,
    DateTime? createdAt,
    DateTime? updatedAt,
  })  : id = id ?? const Uuid().v4(),
        createdAt = createdAt ?? DateTime.now(),
        updatedAt = updatedAt ?? DateTime.now();

  factory Rating.fromJson(Map<String, dynamic> json) {
    return Rating(
      id: json['id'] as String,
      userId: json['user_id'] as String,
      articleId: json['article_id'] as String,
      rating: json['rating'] as int,
      review: json['review'] as String?,
      createdAt: DateTime.parse(json['created_at'] as String),
      updatedAt: DateTime.parse(json['updated_at'] as String),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'user_id': userId,
      'article_id': articleId,
      'rating': rating,
      'review': review,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
    };
  }
}

/// Bookmark model
class Bookmark {
  final String id;
  final String userId;
  final String? postId;
  final String? articleId;
  final String? resourceId;
  final DateTime createdAt;

  /// Display metadata populated by joined queries from `loadUserBookmarks`.
  final String? title;
  final String? articleSlug;

  Bookmark({
    String? id,
    required this.userId,
    this.postId,
    this.articleId,
    this.resourceId,
    DateTime? createdAt,
    this.title,
    this.articleSlug,
  })  : id = id ?? const Uuid().v4(),
        createdAt = createdAt ?? DateTime.now();

  factory Bookmark.fromJson(Map<String, dynamic> json) {
    final post = json['post'];
    final article = json['article'];
    final resource = json['resource'];
    return Bookmark(
      id: json['id'] as String,
      userId: json['user_id'] as String,
      postId: json['post_id'] as String?,
      articleId: json['article_id'] as String?,
      resourceId: json['resource_id'] as String?,
      createdAt: DateTime.parse(json['created_at'] as String),
      title: (post is Map ? post['title'] : null) as String? ??
          (article is Map ? article['title'] : null) as String? ??
          (resource is Map ? resource['title'] : null) as String? ??
          json['title'] as String?,
      articleSlug: (article is Map ? article['slug'] : null) as String? ??
          json['slug'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'user_id': userId,
      'post_id': postId,
      'article_id': articleId,
      'resource_id': resourceId,
      'created_at': createdAt.toIso8601String(),
    };
  }
}

/// Report model
class Report {
  final String id;
  final String reporterId;
  final String? postId;
  final String? commentId;
  final String? articleId;
  final String reason;
  final String status; // pending, reviewed, resolved, dismissed
  final String? adminNotes;
  final String? reviewedBy;
  final DateTime? reviewedAt;
  final DateTime createdAt;

  Report({
    String? id,
    required this.reporterId,
    this.postId,
    this.commentId,
    this.articleId,
    required this.reason,
    this.status = 'pending',
    this.adminNotes,
    this.reviewedBy,
    this.reviewedAt,
    DateTime? createdAt,
  })  : id = id ?? const Uuid().v4(),
        createdAt = createdAt ?? DateTime.now();

  factory Report.fromJson(Map<String, dynamic> json) {
    return Report(
      id: json['id'] as String,
      reporterId: json['reporter_id'] as String,
      postId: json['post_id'] as String?,
      commentId: json['comment_id'] as String?,
      articleId: json['article_id'] as String?,
      reason: json['reason'] as String,
      status: json['status'] as String? ?? 'pending',
      adminNotes: json['admin_notes'] as String?,
      reviewedBy: json['reviewed_by'] as String?,
      reviewedAt: json['reviewed_at'] != null
          ? DateTime.parse(json['reviewed_at'] as String)
          : null,
      createdAt: DateTime.parse(json['created_at'] as String),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'reporter_id': reporterId,
      'post_id': postId,
      'comment_id': commentId,
      'article_id': articleId,
      'reason': reason,
      'status': status,
      'admin_notes': adminNotes,
      'reviewed_by': reviewedBy,
      'reviewed_at': reviewedAt?.toIso8601String(),
      'created_at': createdAt.toIso8601String(),
    };
  }
}

/// Community Notification model
class CommunityNotification {
  final String id;
  final String userId;
  final String type;
  final String title;
  final String? message;
  final String? relatedId;
  final String? relatedType;
  final bool isRead;
  final DateTime createdAt;

  CommunityNotification({
    String? id,
    required this.userId,
    required this.type,
    required this.title,
    this.message,
    this.relatedId,
    this.relatedType,
    this.isRead = false,
    DateTime? createdAt,
  })  : id = id ?? const Uuid().v4(),
        createdAt = createdAt ?? DateTime.now();

  factory CommunityNotification.fromJson(Map<String, dynamic> json) {
    return CommunityNotification(
      id: json['id'] as String,
      userId: json['user_id'] as String,
      type: json['type'] as String,
      title: json['title'] as String,
      message: json['message'] as String?,
      relatedId: json['related_id'] as String?,
      relatedType: json['related_type'] as String?,
      isRead: json['is_read'] as bool? ?? false,
      createdAt: DateTime.parse(json['created_at'] as String),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'user_id': userId,
      'type': type,
      'title': title,
      'message': message,
      'related_id': relatedId,
      'related_type': relatedType,
      'is_read': isRead,
      'created_at': createdAt.toIso8601String(),
    };
  }

  CommunityNotification copyWith({
    String? id,
    String? userId,
    String? type,
    String? title,
    String? message,
    String? relatedId,
    String? relatedType,
    bool? isRead,
    DateTime? createdAt,
  }) {
    return CommunityNotification(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      type: type ?? this.type,
      title: title ?? this.title,
      message: message ?? this.message,
      relatedId: relatedId ?? this.relatedId,
      relatedType: relatedType ?? this.relatedType,
      isRead: isRead ?? this.isRead,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}

/// Lesson Progress model
class LessonProgress {
  final String id;
  final String userId;
  final String lessonId;
  final bool completed;
  final int progressPercentage;
  final String? lastPosition; // JSON string
  final DateTime? completedAt;
  final DateTime createdAt;
  final DateTime updatedAt;

  LessonProgress({
    String? id,
    required this.userId,
    required this.lessonId,
    this.completed = false,
    this.progressPercentage = 0,
    this.lastPosition,
    this.completedAt,
    DateTime? createdAt,
    DateTime? updatedAt,
  })  : id = id ?? const Uuid().v4(),
        createdAt = createdAt ?? DateTime.now(),
        updatedAt = updatedAt ?? DateTime.now();

  factory LessonProgress.fromJson(Map<String, dynamic> json) {
    return LessonProgress(
      id: json['id'] as String,
      userId: json['user_id'] as String,
      lessonId: json['lesson_id'] as String,
      completed: json['completed'] as bool? ?? false,
      progressPercentage: json['progress_percentage'] as int? ?? 0,
      lastPosition: json['last_position'] as String?,
      completedAt: json['completed_at'] != null
          ? DateTime.parse(json['completed_at'] as String)
          : null,
      createdAt: DateTime.parse(json['created_at'] as String),
      updatedAt: DateTime.parse(json['updated_at'] as String),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'user_id': userId,
      'lesson_id': lessonId,
      'completed': completed,
      'progress_percentage': progressPercentage,
      'last_position': lastPosition,
      'completed_at': completedAt?.toIso8601String(),
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
    };
  }
}