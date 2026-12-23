import 'package:flutter/material.dart';

import '../models/community.dart';
import 'supabase_service.dart';
import 'auth_service.dart';

/// Service for managing community features (posts, articles, comments, likes, etc.)
class CommunityService extends ChangeNotifier {
  CommunityService._();

  static final CommunityService instance = CommunityService._();

  List<Post> _posts = [];
  List<Article> _articles = [];
  List<Comment> _comments = [];
  List<CommunityNotification> _notifications = [];
  bool _isLoading = false;
  String? _errorMessage;

  List<Post> get posts => List.unmodifiable(_posts);
  List<Article> get articles => List.unmodifiable(_articles);
  List<Comment> get comments => List.unmodifiable(_comments);
  List<CommunityNotification> get notifications =>
      List.unmodifiable(_notifications);
  bool get isLoading => _isLoading;
  bool get isLoadingArticles => _isLoading;
  bool get isLoadingPosts => _isLoading;
  String? get errorMessage => _errorMessage;

  /// Load posts with optional filters
  Future<void> loadPosts({
    PostCategory? category,
    int limit = 20,
    int offset = 0,
    bool includePinned = true,
  }) async {
    _setLoading(true);
    _clearError();

    try {
      var queryBuilder = SupabaseService.instance.db
          .from('posts')
          .select('''
            *,
            profiles!author_id(username, full_name, avatar_url),
            likes(count),
            comments(count)
          ''')
          .eq('is_published', true);

      if (category != null) {
        queryBuilder = queryBuilder.eq('category', category.value);
      }

      // Order: pinned first, then by creation date
      final response = await queryBuilder
          .order('is_pinned', ascending: false)
          .order('created_at', ascending: false)
          .range(offset, offset + limit - 1);

      _posts = (response as List)
          .map((json) => _parsePostWithCounts(json as Map<String, dynamic>))
          .toList();
      notifyListeners();
    } catch (e) {
      _errorMessage = 'Failed to load posts';
      debugPrint('Error loading posts: $e');
    } finally {
      _setLoading(false);
    }
  }

  /// Load a single post with details
  Future<Post?> loadPost(String postId) async {
    try {
      final response = await SupabaseService.instance.db
          .from('posts')
          .select('''
            *,
            profiles!author_id(username, full_name, avatar_url),
            likes(count),
            comments(count)
          ''')
          .eq('id', postId)
          .single();

      return _parsePostWithCounts(response);
    } catch (e) {
      debugPrint('Error loading post: $e');
      return null;
    }
  }

  Post _parsePostWithCounts(Map<String, dynamic> json) {
    final post = Post.fromJson(json);
    post.authorName =
        json['profiles']?['full_name'] as String? ??
        json['profiles']?['username'] as String?;
    post.authorAvatarUrl = json['profiles']?['avatar_url'] as String?;
    post.likeCount = (json['likes'] as List?)?.length ?? 0;
    post.commentCount = (json['comments'] as List?)?.length ?? 0;

    // Check if current user liked/bookmarked
    final currentUserId = AuthService.instance.currentUser?.id;
    if (currentUserId != null) {
      // This would need a separate query or we can include in select
      post.isLikedByCurrentUser = false;
      post.isBookmarkedByCurrentUser = false;
    }

    return post;
  }

  /// Create a new post
  Future<Post?> createPost({
    required String title,
    required String content,
    required PostCategory category,
    List<String> images = const [],
    List<String> attachments = const [],
  }) async {
    if (!AuthService.instance.isAuthenticated) {
      _errorMessage = 'Please log in to create a post';
      notifyListeners();
      return null;
    }

    final user = AuthService.instance.currentUser!;

    _setLoading(true);
    _clearError();

    try {
      final post = Post(
        authorId: user.id,
        title: title,
        content: content,
        category: category,
        images: images,
        attachments: attachments,
      );

      final response = await SupabaseService.instance.db
          .from('posts')
          .insert(post.toJson())
          .select('''
            *,
            profiles!author_id(username, full_name, avatar_url)
          ''')
          .single();

      final newPost = _parsePostWithCounts(response);
      _posts.insert(0, newPost);
      notifyListeners();

      return newPost;
    } catch (e) {
      _errorMessage = 'Failed to create post';
      debugPrint('Error creating post: $e');
      return null;
    } finally {
      _setLoading(false);
    }
  }

  /// Update a post
  Future<bool> updatePost(
    String postId, {
    String? title,
    String? content,
  }) async {
    if (!AuthService.instance.isAuthenticated) return false;

    final user = AuthService.instance.currentUser!;

    try {
      final updates = <String, dynamic>{};
      if (title != null) updates['title'] = title;
      if (content != null) updates['content'] = content;

      await SupabaseService.instance.db
          .from('posts')
          .update(updates)
          .eq('id', postId)
          .eq('author_id', user.id); // Only author can update

      final index = _posts.indexWhere((p) => p.id == postId);
      if (index != -1) {
        _posts[index] = _posts[index].copyWith(
          title: title ?? _posts[index].title,
          content: content ?? _posts[index].content,
          updatedAt: DateTime.now(),
        );
        notifyListeners();
      }
      return true;
    } catch (e) {
      debugPrint('Error updating post: $e');
      return false;
    }
  }

  /// Delete a post
  Future<bool> deletePost(String postId) async {
    if (!AuthService.instance.isAuthenticated) return false;

    final user = AuthService.instance.currentUser!;

    try {
      await SupabaseService.instance.db
          .from('posts')
          .delete()
          .eq('id', postId)
          .eq(
            'author_id',
            user.id,
          ); // Only author can delete (admins handled by RLS)

      _posts.removeWhere((p) => p.id == postId);
      notifyListeners();
      return true;
    } catch (e) {
      debugPrint('Error deleting post: $e');
      return false;
    }
  }

  /// Like/Unlike a post
  Future<bool> toggleLikePost(String postId) async {
    if (!AuthService.instance.isAuthenticated) return false;

    final userId = AuthService.instance.currentUser!.id;

    try {
      // Check if already liked
      final existing = await SupabaseService.instance.db
          .from('likes')
          .select()
          .eq('user_id', userId)
          .eq('post_id', postId)
          .maybeSingle();

      if (existing != null) {
        // Unlike
        await SupabaseService.instance.db
            .from('likes')
            .delete()
            .eq('user_id', userId)
            .eq('post_id', postId);

        // Update local count
        final index = _posts.indexWhere((p) => p.id == postId);
        if (index != -1) {
          _posts[index] = _posts[index].copyWith();
          _posts[index].likeCount = (_posts[index].likeCount ?? 1) - 1;
          _posts[index].isLikedByCurrentUser = false;
          notifyListeners();
        }
      } else {
        // Like
        await SupabaseService.instance.db.from('likes').insert({
          'user_id': userId,
          'post_id': postId,
        });

        // Update local count
        final index = _posts.indexWhere((p) => p.id == postId);
        if (index != -1) {
          _posts[index] = _posts[index].copyWith();
          _posts[index].likeCount = (_posts[index].likeCount ?? 0) + 1;
          _posts[index].isLikedByCurrentUser = true;
          notifyListeners();
        }
      }
      return true;
    } catch (e) {
      debugPrint('Error toggling like: $e');
      return false;
    }
  }

  /// Load comments for a post
  Future<void> loadComments(String postId) async {
    _setLoading(true);
    _clearError();

    try {
      final response = await SupabaseService.instance.db
          .from('comments')
          .select('''
            *,
            profiles!author_id(username, full_name, avatar_url),
            likes(count)
          ''')
          .eq('post_id', postId)
          .isFilter('parent_id', null) // Top-level comments only
          .order('created_at', ascending: true);

      _comments = (response as List)
          .map((json) => _parseCommentWithCounts(json as Map<String, dynamic>))
          .toList();

      // Load replies for each comment
      for (final comment in _comments) {
        await _loadReplies(comment.id);
      }

      notifyListeners();
    } catch (e) {
      _errorMessage = 'Failed to load comments';
      debugPrint('Error loading comments: $e');
    } finally {
      _setLoading(false);
    }
  }

  Future<void> _loadReplies(String parentId) async {
    try {
      final response = await SupabaseService.instance.db
          .from('comments')
          .select('''
            *,
            profiles!author_id(username, full_name, avatar_url),
            likes(count)
          ''')
          .eq('parent_id', parentId)
          .order('created_at', ascending: true);

      final replies = (response as List)
          .map((json) => _parseCommentWithCounts(json as Map<String, dynamic>))
          .toList();

      final parentIndex = _comments.indexWhere((c) => c.id == parentId);
      if (parentIndex != -1) {
        _comments[parentIndex].replies = replies;
      }
    } catch (e) {
      debugPrint('Error loading replies: $e');
    }
  }

  Comment _parseCommentWithCounts(Map<String, dynamic> json) {
    final comment = Comment.fromJson(json);
    comment.authorName =
        json['profiles']?['full_name'] as String? ??
        json['profiles']?['username'] as String?;
    comment.authorAvatarUrl = json['profiles']?['avatar_url'] as String?;
    comment.likeCount = (json['likes'] as List?)?.length ?? 0;
    return comment;
  }

  /// Create a comment
  Future<Comment?> createComment({
    required String postId,
    required String content,
    String? parentId,
  }) async {
    if (!AuthService.instance.isAuthenticated) {
      _errorMessage = 'Please log in to comment';
      notifyListeners();
      return null;
    }

    final user = AuthService.instance.currentUser!;

    try {
      final comment = Comment(
        postId: postId,
        authorId: user.id,
        parentId: parentId,
        content: content,
      );

      final response = await SupabaseService.instance.db
          .from('comments')
          .insert(comment.toJson())
          .select('''
            *,
            profiles!author_id(username, full_name, avatar_url)
          ''')
          .single();

      final newComment = _parseCommentWithCounts(response);

      if (parentId == null) {
        _comments.add(newComment);
      } else {
        final parentIndex = _comments.indexWhere((c) => c.id == parentId);
        if (parentIndex != -1) {
          _comments[parentIndex].replies ??= [];
          _comments[parentIndex].replies!.add(newComment);
        }
      }
      notifyListeners();

      return newComment;
    } catch (e) {
      _errorMessage = 'Failed to create comment';
      debugPrint('Error creating comment: $e');
      return null;
    }
  }

  /// Toggle like on comment
  Future<bool> toggleLikeComment(String commentId) async {
    if (!AuthService.instance.isAuthenticated) return false;

    final userId = AuthService.instance.currentUser!.id;

    try {
      final existing = await SupabaseService.instance.db
          .from('likes')
          .select()
          .eq('user_id', userId)
          .eq('comment_id', commentId)
          .maybeSingle();

      if (existing != null) {
        await SupabaseService.instance.db
            .from('likes')
            .delete()
            .eq('user_id', userId)
            .eq('comment_id', commentId);
      } else {
        await SupabaseService.instance.db.from('likes').insert({
          'user_id': userId,
          'comment_id': commentId,
        });
      }

      // Update local
      _updateCommentLikeCount(commentId, existing == null);
      return true;
    } catch (e) {
      debugPrint('Error toggling comment like: $e');
      return false;
    }
  }

  void _updateCommentLikeCount(String commentId, bool liked) {
    // Check top-level comments
    int index = _comments.indexWhere((c) => c.id == commentId);
    if (index != -1) {
      _comments[index].likeCount =
          (_comments[index].likeCount ?? 0) + (liked ? 1 : -1);
      _comments[index].isLikedByCurrentUser = liked;
      notifyListeners();
      return;
    }

    // Check replies
    for (final comment in _comments) {
      if (comment.replies != null) {
        final replyIndex = comment.replies!.indexWhere(
          (r) => r.id == commentId,
        );
        if (replyIndex != -1) {
          comment.replies![replyIndex].likeCount =
              (comment.replies![replyIndex].likeCount ?? 0) + (liked ? 1 : -1);
          comment.replies![replyIndex].isLikedByCurrentUser = liked;
          notifyListeners();
          return;
        }
      }
    }
  }

  // ========== ARTICLES ==========

  /// Load articles with optional filters
  Future<void> loadArticles({
    PostCategory? category,
    String? searchQuery,
    int limit = 20,
    int offset = 0,
    bool publishedOnly = true,
  }) async {
    _setLoading(true);
    _clearError();

    try {
      var queryBuilder = SupabaseService.instance.db.from('articles').select('''
            *,
            profiles!author_id(username, full_name, avatar_url),
            likes(count),
            comments(count),
            ratings(rating)
          ''');

      if (publishedOnly) {
        queryBuilder = queryBuilder.eq('is_published', true);
      }
      if (category != null) {
        queryBuilder = queryBuilder.eq('category', category.value);
      }
      final query = searchQuery?.trim();
      if (query != null && query.isNotEmpty) {
        queryBuilder = queryBuilder.or(
          'title.ilike.%$query%,content.ilike.%$query%',
        );
      }

      final response = await queryBuilder
          .order('published_at', ascending: false)
          .range(offset, offset + limit - 1);

      _articles = (response as List)
          .map((json) => _parseArticleWithCounts(json as Map<String, dynamic>))
          .toList();
      notifyListeners();
    } catch (e) {
      _errorMessage = 'Failed to load articles';
      debugPrint('Error loading articles: $e');
    } finally {
      _setLoading(false);
    }
  }

  Article _parseArticleWithCounts(Map<String, dynamic> json) {
    final article = Article.fromJson(json);
    article.authorName =
        json['profiles']?['full_name'] as String? ??
        json['profiles']?['username'] as String?;
    article.authorAvatarUrl = json['profiles']?['avatar_url'] as String?;
    article.likeCount = (json['likes'] as List?)?.length ?? 0;
    article.commentCount = (json['comments'] as List?)?.length ?? 0;

    final ratings = json['ratings'] as List?;
    if (ratings != null && ratings.isNotEmpty) {
      final sum = ratings.fold(0, (acc, r) => acc + (r['rating'] as int? ?? 0));
      article.averageRating = sum / ratings.length;
      article.ratingCount = ratings.length;
    }

    return article;
  }

  /// Load single article
  Future<Article?> loadArticle(String slug) async {
    try {
      final response = await SupabaseService.instance.db
          .from('articles')
          .select('''
            *,
            profiles!author_id(username, full_name, avatar_url),
            likes(count),
            comments(count),
            ratings(rating)
          ''')
          .eq('slug', slug)
          .single();

      return _parseArticleWithCounts(response);
    } catch (e) {
      debugPrint('Error loading article: $e');
      return null;
    }
  }

  /// Create article
  Future<Article?> createArticle({
    required String title,
    required String content,
    required PostCategory category,
    String? coverImageUrl,
    bool isPublished = false,
  }) async {
    if (!AuthService.instance.isAuthenticated) {
      _errorMessage = 'Please log in to create an article';
      notifyListeners();
      return null;
    }

    final user = AuthService.instance.currentUser!;
    if (!user.canPublishArticles) {
      _errorMessage = 'Only engineers and admins can publish articles';
      notifyListeners();
      return null;
    }

    // Generate slug from title
    final slug = _generateSlug(title);

    try {
      final article = Article(
        authorId: user.id,
        title: title,
        slug: slug,
        content: content,
        category: category,
        coverImageUrl: coverImageUrl,
        isPublished: isPublished,
        publishedAt: isPublished ? DateTime.now() : null,
      );

      final response = await SupabaseService.instance.db
          .from('articles')
          .insert(article.toJson())
          .select('''
            *,
            profiles!author_id(username, full_name, avatar_url)
          ''')
          .single();

      final newArticle = _parseArticleWithCounts(response);
      _articles.insert(0, newArticle);
      notifyListeners();

      return newArticle;
    } catch (e) {
      _errorMessage = 'Failed to create article';
      debugPrint('Error creating article: $e');
      return null;
    }
  }

  /// Toggle like on article
  Future<bool> toggleLikeArticle(String articleId) async {
    if (!AuthService.instance.isAuthenticated) return false;

    final userId = AuthService.instance.currentUser!.id;

    try {
      final existing = await SupabaseService.instance.db
          .from('likes')
          .select()
          .eq('user_id', userId)
          .eq('article_id', articleId)
          .maybeSingle();

      if (existing != null) {
        await SupabaseService.instance.db
            .from('likes')
            .delete()
            .eq('user_id', userId)
            .eq('article_id', articleId);
      } else {
        await SupabaseService.instance.db.from('likes').insert({
          'user_id': userId,
          'article_id': articleId,
        });
      }

      final index = _articles.indexWhere((a) => a.id == articleId);
      if (index != -1) {
        _articles[index].likeCount =
            (_articles[index].likeCount ?? 0) + (existing == null ? 1 : -1);
        _articles[index].isLikedByCurrentUser = existing == null;
        notifyListeners();
      }
      return true;
    } catch (e) {
      debugPrint('Error toggling article like: $e');
      return false;
    }
  }

  /// Rate article
  Future<bool> rateArticle(
    String articleId,
    int rating, {
    String? review,
  }) async {
    if (!AuthService.instance.isAuthenticated) return false;
    if (rating < 1 || rating > 5) return false;

    final userId = AuthService.instance.currentUser!.id;

    try {
      await SupabaseService.instance.db.from('ratings').upsert({
        'user_id': userId,
        'article_id': articleId,
        'rating': rating,
        'review': review,
      });

      // Refresh article
      await loadArticle(_articles.firstWhere((a) => a.id == articleId).slug);
      return true;
    } catch (e) {
      debugPrint('Error rating article: $e');
      return false;
    }
  }

  /// Load posts by a specific user
  Future<void> loadUserPosts(String userId) async {
    _setLoading(true);
    _clearError();

    try {
      final response = await SupabaseService.instance.db
          .from('posts')
          .select('''
            *,
            profiles!author_id(username, full_name, avatar_url),
            likes(count),
            comments(count)
          ''')
          .eq('author_id', userId)
          .order('created_at', ascending: false)
          .limit(50);

      _posts = (response as List)
          .map((json) => _parsePostWithCounts(json as Map<String, dynamic>))
          .toList();
      notifyListeners();
    } catch (e) {
      _errorMessage = 'Failed to load user posts';
      debugPrint('Error loading user posts: $e');
    } finally {
      _setLoading(false);
    }
  }

  /// Load articles by a specific user
  Future<void> loadUserArticles(String userId) async {
    _setLoading(true);
    _clearError();

    try {
      final response = await SupabaseService.instance.db
          .from('articles')
          .select('''
            *,
            profiles!author_id(username, full_name, avatar_url),
            likes(count),
            comments(count),
            ratings(rating)
          ''')
          .eq('author_id', userId)
          .order('created_at', ascending: false)
          .limit(50);

      _articles = (response as List)
          .map((json) => _parseArticleWithCounts(json as Map<String, dynamic>))
          .toList();
      notifyListeners();
    } catch (e) {
      _errorMessage = 'Failed to load user articles';
      debugPrint('Error loading user articles: $e');
    } finally {
      _setLoading(false);
    }
  }

  // ========== BOOKMARKS ==========

  /// Toggle bookmark
  Future<bool> toggleBookmark({
    required String userId,
    String? postId,
    String? articleId,
    String? resourceId,
  }) async {
    if (!AuthService.instance.isAuthenticated) return false;

    try {
      String? existingId;
      if (postId != null) {
        existingId =
            (await SupabaseService.instance.db
                    .from('bookmarks')
                    .select('id')
                    .eq('user_id', userId)
                    .eq('post_id', postId)
                    .maybeSingle())?['id']
                as String?;
      } else if (articleId != null) {
        existingId =
            (await SupabaseService.instance.db
                    .from('bookmarks')
                    .select('id')
                    .eq('user_id', userId)
                    .eq('article_id', articleId)
                    .maybeSingle())?['id']
                as String?;
      } else if (resourceId != null) {
        existingId =
            (await SupabaseService.instance.db
                    .from('bookmarks')
                    .select('id')
                    .eq('user_id', userId)
                    .eq('resource_id', resourceId)
                    .maybeSingle())?['id']
                as String?;
      }

      if (existingId != null) {
        await SupabaseService.instance.db
            .from('bookmarks')
            .delete()
            .eq('id', existingId);
        return false; // Removed
      } else {
        await SupabaseService.instance.db.from('bookmarks').insert({
          'user_id': userId,
          'post_id': postId,
          'article_id': articleId,
          'resource_id': resourceId,
        });
        return true; // Added
      }
    } catch (e) {
      debugPrint('Error toggling bookmark: $e');
      return false;
    }
  }

  /// Load user bookmarks
  Future<List<Bookmark>> loadUserBookmarks() async {
    if (!AuthService.instance.isAuthenticated) return [];

    final userId = AuthService.instance.currentUser!.id;

    try {
      final response = await SupabaseService.instance.db
          .from('bookmarks')
          .select()
          .eq('user_id', userId)
          .order('created_at', ascending: false);

      return (response as List)
          .map((json) => Bookmark.fromJson(json as Map<String, dynamic>))
          .toList();
    } catch (e) {
      debugPrint('Error loading bookmarks: $e');
      return [];
    }
  }

  // ========== NOTIFICATIONS ==========

  /// Load user notifications
  Future<void> loadNotifications() async {
    if (!AuthService.instance.isAuthenticated) return;

    final userId = AuthService.instance.currentUser!.id;

    try {
      final response = await SupabaseService.instance.db
          .from('notifications')
          .select()
          .eq('user_id', userId)
          .order('created_at', ascending: false)
          .limit(50);

      _notifications = (response as List)
          .map(
            (json) =>
                CommunityNotification.fromJson(json as Map<String, dynamic>),
          )
          .toList();
      notifyListeners();
    } catch (e) {
      debugPrint('Error loading notifications: $e');
    }
  }

  /// Mark notification as read
  Future<bool> markNotificationRead(String notificationId) async {
    if (!AuthService.instance.isAuthenticated) return false;

    try {
      await SupabaseService.instance.db
          .from('notifications')
          .update({'is_read': true})
          .eq('id', notificationId)
          .eq('user_id', AuthService.instance.currentUser!.id);

      final index = _notifications.indexWhere((n) => n.id == notificationId);
      if (index != -1) {
        _notifications[index] = _notifications[index].copyWith(isRead: true);
        notifyListeners();
      }
      return true;
    } catch (e) {
      debugPrint('Error marking notification read: $e');
      return false;
    }
  }

  String _generateSlug(String title) {
    final slug = title
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]+'), '-')
        .replaceAll(RegExp(r'^-+|-+$'), '');
    // Clamp the slug itself: its length differs from title.length whenever
    // punctuation or repeated spaces were collapsed.
    return slug.length > 80 ? slug.substring(0, 80) : slug;
  }

  void _setLoading(bool loading) {
    _isLoading = loading;
    notifyListeners();
  }

  void _clearError() {
    _errorMessage = null;
  }
}
