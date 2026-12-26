import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart' show XFile;
import 'package:supabase_flutter/supabase_flutter.dart'
    show FileOptions, PostgrestException;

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

  /// Bumped whenever user-owned content or bookmarks change. The profile screen
  /// listens for this so its counts refresh after publishing or bookmarking
  /// without requiring a full page reload.
  int _revision = 0;

  int get revision => _revision;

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
      await _applyPostBookmarks(_posts);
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

      final post = _parsePostWithCounts(response);
      post.isBookmarkedByCurrentUser = await _isBookmarked(postId: post.id);
      return post;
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
    return post;
  }

  Future<Set<String>> _bookmarkedIdsFor(
    String column,
    List<String> ids,
  ) async {
    if (ids.isEmpty) return {};
    final userId = AuthService.instance.currentUser?.id;
    if (userId == null) return {};
    try {
      final response = await SupabaseService.instance.db
          .from('bookmarks')
          .select(column)
          .eq('user_id', userId)
          .inFilter(column, ids);
      return (response as List)
          .map((row) => (row as Map<String, dynamic>)[column] as String?)
          .whereType<String>()
          .toSet();
    } catch (e) {
      debugPrint('Error loading bookmark flags: $e');
      return {};
    }
  }

  Future<bool> _isBookmarked({
    String? postId,
    String? articleId,
    String? resourceId,
  }) async {
    final userId = AuthService.instance.currentUser?.id;
    if (userId == null) return false;
    try {
      var query = SupabaseService.instance.db
          .from('bookmarks')
          .select('id')
          .eq('user_id', userId);
      if (postId != null) {
        query = query.eq('post_id', postId);
      } else if (articleId != null) {
        query = query.eq('article_id', articleId);
      } else if (resourceId != null) {
        query = query.eq('resource_id', resourceId);
      } else {
        return false;
      }
      final response = await query.maybeSingle();
      return response != null;
    } catch (e) {
      debugPrint('Error checking bookmark: $e');
      return false;
    }
  }

  Future<void> _applyPostBookmarks(List<Post> posts) async {
    final ids = await _bookmarkedIdsFor(
      'post_id',
      posts.map((post) => post.id).toList(),
    );
    for (final post in posts) {
      post.isBookmarkedByCurrentUser = ids.contains(post.id);
    }
  }

  Future<void> _applyArticleBookmarks(List<Article> articles) async {
    final ids = await _bookmarkedIdsFor(
      'article_id',
      articles.map((article) => article.id).toList(),
    );
    for (final article in articles) {
      article.isBookmarkedByCurrentUser = ids.contains(article.id);
    }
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
      _revision++;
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
        _revision++;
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
      _revision++;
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
      await _applyArticleBookmarks(_articles);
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

      final article = _parseArticleWithCounts(response);
      article.isBookmarkedByCurrentUser = await _isBookmarked(
        articleId: article.id,
      );
      return article;
    } catch (e) {
      debugPrint('Error loading article: $e');
      return null;
    }
  }

  /// Upload an article cover image to the public `article-covers` bucket.
  Future<String?> uploadArticleCover(XFile file) async {
    final user = AuthService.instance.currentUser;
    if (user == null || !user.canPublishArticles) {
      _errorMessage = 'Only engineers and admins can upload article covers';
      notifyListeners();
      return null;
    }

    _clearError();
    try {
      final allowed = const {
        'jpg': 'image/jpeg',
        'jpeg': 'image/jpeg',
        'png': 'image/png',
        'webp': 'image/webp',
        'gif': 'image/gif',
      };
      final rawExt = (file.name.contains('.')
              ? file.name.split('.').last
              : file.path.split('.').last)
          .toLowerCase();
      final ext = allowed.containsKey(rawExt) ? rawExt : 'jpg';
      final contentType = allowed[ext]!;
      final bytes = await file.readAsBytes();
      final path = '${user.id}/${DateTime.now().millisecondsSinceEpoch}.$ext';

      await SupabaseService.instance.client.storage
          .from('article-covers')
          .uploadBinary(
            path,
            bytes,
            fileOptions: FileOptions(
              contentType: contentType,
              cacheControl: '3600',
            ),
          );

      return SupabaseService.instance.client.storage
          .from('article-covers')
          .getPublicUrl(path);
    } catch (e) {
      _errorMessage = 'Failed to upload cover image';
      debugPrint('Error uploading article cover: $e');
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

    _clearError();

    // Generate slug from title. Retry with a suffix if another article
    // already uses the same slug so publishing never fails on duplicates.
    final baseSlug = _generateSlug(title);
    var slug = baseSlug.isEmpty
        ? 'article-${DateTime.now().millisecondsSinceEpoch}'
        : baseSlug;

    try {
      for (var attempt = 0; attempt < 3; attempt++) {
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

        try {
          final response = await SupabaseService.instance.db
              .from('articles')
              .insert(article.toJson())
              .select('''
                *,
                profiles!author_id(username, full_name, avatar_url)
              ''')
              .single();

          final newArticle = _parseArticleWithCounts(response);
          newArticle.isBookmarkedByCurrentUser = false;
          _articles.insert(0, newArticle);
          _revision++;
          notifyListeners();

          return newArticle;
        } on PostgrestException catch (e) {
          if (e.code == '23505' && attempt < 2) {
            slug =
                '$baseSlug-${DateTime.now().millisecondsSinceEpoch}-${attempt + 1}';
            continue;
          }
          rethrow;
        }
      }
      return null;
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
      await _applyPostBookmarks(_posts);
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
      await _applyArticleBookmarks(_articles);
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
        _setBookmarkFlag(
          postId: postId,
          articleId: articleId,
          value: false,
        );
        _revision++;
        notifyListeners();
        return false; // Removed
      } else {
        await SupabaseService.instance.db.from('bookmarks').insert({
          'user_id': userId,
          'post_id': postId,
          'article_id': articleId,
          'resource_id': resourceId,
        });
        _setBookmarkFlag(
          postId: postId,
          articleId: articleId,
          value: true,
        );
        _revision++;
        notifyListeners();
        return true; // Added
      }
    } catch (e) {
      debugPrint('Error toggling bookmark: $e');
      return false;
    }
  }

  void _setBookmarkFlag({
    String? postId,
    String? articleId,
    required bool value,
  }) {
    if (postId != null) {
      final index = _posts.indexWhere((post) => post.id == postId);
      if (index != -1) {
        _posts[index].isBookmarkedByCurrentUser = value;
      }
    } else if (articleId != null) {
      final index = _articles.indexWhere((article) => article.id == articleId);
      if (index != -1) {
        _articles[index].isBookmarkedByCurrentUser = value;
      }
    }
  }

  /// Load user bookmarks with the title (and article slug) of the saved item.
  Future<List<Bookmark>> loadUserBookmarks() async {
    if (!AuthService.instance.isAuthenticated) return [];

    final userId = AuthService.instance.currentUser!.id;

    try {
      final response = await SupabaseService.instance.db
          .from('bookmarks')
          .select('''
            *,
            post:posts!post_id(id, title),
            article:articles!article_id(id, title, slug),
            resource:resources!resource_id(id, title)
          ''')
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
