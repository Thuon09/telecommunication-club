import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';

import '../../../models/community.dart';
import '../../../services/community_service.dart';
import '../../../services/auth_service.dart';
import '../../../theme.dart';
import '../../../widgets/site_scaffold.dart';
import '../../../widgets/responsive.dart';
import '../../../widgets/buttons.dart';

class ArticleDetailScreen extends StatefulWidget {
  final String slug;

  const ArticleDetailScreen({super.key, required this.slug});

  @override
  State<ArticleDetailScreen> createState() => _ArticleDetailScreenState();
}

class _ArticleDetailScreenState extends State<ArticleDetailScreen> {
  Article? _article;
  final _commentController = TextEditingController();
  String? _replyingToCommentId;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadArticle();
    });
  }

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  Future<void> _loadArticle() async {
    final communityService = context.read<CommunityService>();
    final loaded = await communityService.loadArticle(widget.slug);
    if (loaded != null) {
      _article = loaded;
    }
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return Consumer2<CommunityService, AuthService>(
      builder: (context, communityService, authService, _) {
        if (_article == null) {
          return SiteScaffold(
            currentPath: '/article/${widget.slug}',
            sections: [
              const Section(
                top: 100,
                bottom: 100,
                child: Center(child: CircularProgressIndicator()),
              ),
            ],
          );
        }

        return SiteScaffold(
          currentPath: '/article/${widget.slug}',
          sections: [
            Section(
              top: 40,
              bottom: 80,
              child: ContentWidth(
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final isMobile = constraints.maxWidth < 1024;

                    if (isMobile) {
                      return _buildMobileLayout(
                        context,
                        communityService,
                        authService,
                      );
                    }
                    return _buildDesktopLayout(
                      context,
                      communityService,
                      authService,
                    );
                  },
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildMobileLayout(
    BuildContext context,
    CommunityService communityService,
    AuthService authService,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildArticleContent(context, _article!, authService),
        const SizedBox(height: 24),
        _buildCommentsSection(context, communityService, authService),
      ],
    );
  }

  Widget _buildDesktopLayout(
    BuildContext context,
    CommunityService communityService,
    AuthService authService,
  ) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          flex: 3,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildArticleContent(context, _article!, authService),
              const SizedBox(height: 24),
              _buildCommentsSection(context, communityService, authService),
            ],
          ),
        ),
        const SizedBox(width: 32),
        SizedBox(
          width: 320,
          child: _buildSidebar(context, _article!, authService),
        ),
      ],
    );
  }

  Widget _buildArticleContent(
    BuildContext context,
    Article article,
    AuthService authService,
  ) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
        boxShadow: AppTheme.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Cover image
          if (article.coverImageUrl != null)
            ClipRRect(
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(20),
              ),
              child: AspectRatio(
                aspectRatio: 16 / 9,
                child: Image.network(
                  article.coverImageUrl!,
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) => Container(
                    color: AppColors.primary.withValues(alpha: 0.1),
                    child: Icon(
                      article.category.icon,
                      size: 64,
                      color: AppColors.primary.withValues(alpha: 0.5),
                    ),
                  ),
                ),
              ),
            )
          else
            Container(
              height: 240,
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.1),
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(20),
                ),
              ),
              child: Center(
                child: Icon(
                  article.category.icon,
                  size: 64,
                  color: AppColors.primary.withValues(alpha: 0.5),
                ),
              ),
            ),

          // Article content
          Padding(
            padding: const EdgeInsets.all(32),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Category badge
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        article.category.icon,
                        size: 16,
                        color: AppColors.primary,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        article.category.displayName,
                        style: Theme.of(context).textTheme.labelMedium
                            ?.copyWith(
                              color: AppColors.primary,
                              fontWeight: FontWeight.w700,
                            ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),

                // Title
                Text(
                  article.title,
                  style: Theme.of(context).textTheme.displaySmall?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                    height: 1.2,
                  ),
                ),
                const SizedBox(height: 16),

                // Author & Meta
                Row(
                  children: [
                    CircleAvatar(
                      radius: 20,
                      backgroundColor: AppColors.primary.withValues(alpha: 0.1),
                      backgroundImage: article.authorAvatarUrl != null
                          ? NetworkImage(article.authorAvatarUrl!)
                          : null,
                      child: article.authorAvatarUrl == null
                          ? Text(
                              article.authorName?.isNotEmpty == true
                                  ? article.authorName![0].toUpperCase()
                                  : '?',
                              style: TextStyle(
                                color: AppColors.primary,
                                fontWeight: FontWeight.w700,
                                fontSize: 16,
                              ),
                            )
                          : null,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            article.authorName ?? 'Unknown',
                            style: Theme.of(context).textTheme.titleMedium
                                ?.copyWith(
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.textPrimary,
                                ),
                          ),
                          Text(
                            article.publishedAt != null
                                ? 'Published ${DateFormat('MMM d, yyyy').format(article.publishedAt!)}'
                                : 'Draft',
                            style: Theme.of(context).textTheme.bodySmall
                                ?.copyWith(color: AppColors.textMuted),
                          ),
                        ],
                      ),
                    ),
                    if (!article.isPublished &&
                        authService.currentUser?.id == article.authorId)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.orange.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.drafts_rounded,
                              size: 14,
                              color: Colors.orange[700],
                            ),
                            const SizedBox(width: 6),
                            Text(
                              'Draft',
                              style: TextStyle(
                                color: Colors.orange[700],
                                fontWeight: FontWeight.w700,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 24),

                // Stats row
                Wrap(
                  spacing: 24,
                  runSpacing: 12,
                  children: [
                    if (article.readingTimeMinutes != null)
                      _StatChip(
                        icon: Icons.access_time_rounded,
                        label: '${article.readingTimeMinutes} min read',
                      ),
                    _StatChip(
                      icon: Icons.visibility_rounded,
                      label: '${article.viewCount} views',
                    ),
                    _StatChip(
                      icon: Icons.thumb_up_outlined,
                      label: '${article.likeCount ?? 0} likes',
                    ),
                    if (article.averageRating != null)
                      _StatChip(
                        icon: Icons.star_rounded,
                        label:
                            '${article.averageRating!.toStringAsFixed(1)} (${article.ratingCount ?? 0})',
                        color: Colors.amber[700]!,
                      ),
                  ],
                ),

                const SizedBox(height: 32),

                // Article body (Markdown/HTML content)
                _ArticleBody(content: article.content),

                const SizedBox(height: 32),

                // Action buttons
                Row(
                  children: [
                    _ArticleActionButton(
                      icon: _article!.isLikedByCurrentUser ?? false
                          ? Icons.thumb_up_rounded
                          : Icons.thumb_up_outlined,
                      label: '${_article!.likeCount ?? 0}',
                      isActive: _article!.isLikedByCurrentUser ?? false,
                      onTap: () => context
                          .read<CommunityService>()
                          .toggleLikeArticle(_article!.id),
                    ),
                    const SizedBox(width: 16),
                    _ArticleActionButton(
                      icon: Icons.chat_bubble_outline_rounded,
                      label: '${_article!.commentCount ?? 0}',
                      isActive: false,
                      onTap: () {},
                    ),
                    const SizedBox(width: 16),
                    _ArticleActionButton(
                      icon: _article!.isBookmarkedByCurrentUser ?? false
                          ? Icons.bookmark_rounded
                          : Icons.bookmark_outlined,
                      label: 'Save',
                      isActive: _article!.isBookmarkedByCurrentUser ?? false,
                      onTap: () async {
                        await context.read<CommunityService>().toggleBookmark(
                          userId: authService.currentUser!.id,
                          articleId: _article!.id,
                        );
                        await _loadArticle();
                      },
                    ),
                    const Spacer(),
                    if (authService.currentUser?.id == article.authorId) ...[
                      TextButton.icon(
                        icon: const Icon(Icons.edit_outlined, size: 18),
                        label: const Text('Edit'),
                        onPressed: () =>
                            _showEditArticleDialog(context, article),
                      ),
                      const SizedBox(width: 8),
                      TextButton.icon(
                        icon: const Icon(Icons.delete_outlined, size: 18),
                        label: const Text('Delete'),
                        style: TextButton.styleFrom(
                          foregroundColor: AppColors.danger,
                        ),
                        onPressed: () =>
                            _confirmDeleteArticle(context, article),
                      ),
                    ],
                  ],
                ),

                // Rating
                if (authService.isAuthenticated) ...[
                  const SizedBox(height: 24),
                  _buildRatingSection(
                    context,
                    article,
                    context.read<CommunityService>(),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRatingSection(
    BuildContext context,
    Article article,
    CommunityService communityService,
  ) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.surfaceMuted,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Rate this article',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: List.generate(5, (index) {
              final starRating = index + 1;
              final isFilled = (article.currentUserRating ?? 0) >= starRating;
              return GestureDetector(
                onTap: () =>
                    communityService.rateArticle(article.id, starRating),
                child: Icon(
                  isFilled ? Icons.star_rounded : Icons.star_outline_rounded,
                  size: 28,
                  color: isFilled ? Colors.amber[700] : AppColors.textMuted,
                ),
              );
            }),
          ),
          if (article.currentUserRating != null) ...[
            const SizedBox(height: 8),
            Text(
              'You rated this ${article.currentUserRating} star${article.currentUserRating! > 1 ? 's' : ''}',
              style: Theme.of(context).textTheme.bodySmall
                  ?.copyWith(color: AppColors.textSecondary),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildSidebar(
    BuildContext context,
    Article article,
    AuthService authService,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Article info
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.border),
            boxShadow: AppTheme.cardShadow,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Article Info',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 16),
              _InfoRow(label: 'Views', value: '${article.viewCount}'),
              _InfoRow(label: 'Likes', value: '${article.likeCount ?? 0}'),
              _InfoRow(
                label: 'Comments',
                value: '${article.commentCount ?? 0}',
              ),
              if (article.readingTimeMinutes != null)
                _InfoRow(
                  label: 'Read time',
                  value: '${article.readingTimeMinutes} min',
                ),
              _InfoRow(label: 'Category', value: article.category.displayName),
              _InfoRow(
                label: 'Published',
                value: article.publishedAt != null
                    ? DateFormat('MMM d, yyyy').format(article.publishedAt!)
                    : 'Draft',
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // Share
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.border),
            boxShadow: AppTheme.cardShadow,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Share',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  _ShareButton(
                    icon: Icons.link_rounded,
                    label: 'Copy Link',
                    onTap: () {
                      // Copy link
                    },
                  ),
                  const SizedBox(width: 8),
                  _ShareButton(
                    icon: Icons.share_rounded,
                    label: 'Share',
                    onTap: () {
                      // Share
                    },
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // Report
        if (authService.isAuthenticated &&
            authService.currentUser!.id != article.authorId)
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.border),
              boxShadow: AppTheme.cardShadow,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Report',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  'Found inappropriate content? Let us know.',
                  style: Theme.of(context).textTheme.bodySmall
                      ?.copyWith(color: AppColors.textMuted),
                ),
                const SizedBox(height: 16),
                OutlinedButton.icon(
                  icon: const Icon(Icons.flag_outlined, size: 18),
                  label: const Text('Report Article'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.danger,
                    side: BorderSide(color: AppColors.danger),
                  ),
                  onPressed: () => _showReportDialog(context, article),
                ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _buildCommentsSection(
    BuildContext context,
    CommunityService communityService,
    AuthService authService,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              'Comments (${_article!.commentCount ?? 0})',
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            const Spacer(),
            if (authService.isAuthenticated)
              Text(
                'Join the discussion',
                style: Theme.of(context).textTheme.bodyMedium
                    ?.copyWith(color: AppColors.textMuted),
              ),
          ],
        ),
        const SizedBox(height: 16),

        // Add comment form
        if (authService.isAuthenticated) ...[
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.surfaceMuted,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.border),
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    CircleAvatar(
                      radius: 16,
                      backgroundColor: AppColors.primary.withValues(alpha: 0.1),
                      backgroundImage:
                          authService.currentUser?.avatarUrl != null
                          ? NetworkImage(authService.currentUser!.avatarUrl!)
                          : null,
                      child: authService.currentUser?.avatarUrl == null
                          ? Text(
                              authService.currentUser!.initials,
                              style: TextStyle(
                                color: AppColors.primary,
                                fontWeight: FontWeight.w700,
                                fontSize: 12,
                              ),
                            )
                          : null,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextField(
                        controller: _commentController,
                        decoration: InputDecoration(
                          hintText: _replyingToCommentId != null
                              ? 'Write a reply...'
                              : 'Write a comment...',
                          border: InputBorder.none,
                          contentPadding: EdgeInsets.zero,
                        ),
                        maxLines: 3,
                        minLines: 1,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    if (_replyingToCommentId != null)
                      TextButton(
                        onPressed: () =>
                            setState(() => _replyingToCommentId = null),
                        child: const Text('Cancel reply'),
                      ),
                    const Spacer(),
                    FilledButton(
                      onPressed: _commentController.text.trim().isEmpty
                          ? null
                          : () async {
                              await communityService.createComment(
                                postId: _article!.id,
                                content: _commentController.text.trim(),
                                parentId: _replyingToCommentId,
                              );
                              _commentController.clear();
                              setState(() => _replyingToCommentId = null);
                            },
                      child: const Text('Post'),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
        ] else ...[
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: AppColors.surfaceMuted,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.border),
            ),
            child: Column(
              children: [
                Icon(Icons.lock_outline, size: 32, color: AppColors.textMuted),
                const SizedBox(height: 12),
                Text(
                  'Sign in to join the discussion',
                  style: Theme.of(context).textTheme.titleMedium
                      ?.copyWith(color: AppColors.textSecondary),
                ),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    OutlinedButton(
                      onPressed: () =>
                          Navigator.of(context).pushNamed('/login'),
                      child: const Text('Sign In'),
                    ),
                    const SizedBox(width: 12),
                    GradientButton(
                      label: 'Join Club',
                      onPressed: () => Navigator.of(context).pushNamed('/join'),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
        ],

        // Comments list
        _buildCommentsList(
          context,
          communityService.comments,
          communityService,
          authService,
        ),
      ],
    );
  }

  Widget _buildCommentsList(
    BuildContext context,
    List<Comment> comments,
    CommunityService communityService,
    AuthService authService,
  ) {
    if (comments.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(48),
          child: Column(
            children: [
              Icon(
                Icons.chat_bubble_outline_rounded,
                size: 48,
                color: AppColors.textMuted,
              ),
              const SizedBox(height: 16),
              Text(
                'No comments yet',
                style: Theme.of(context).textTheme.titleMedium
                    ?.copyWith(color: AppColors.textSecondary),
              ),
              const SizedBox(height: 8),
              Text(
                'Be the first to share your thoughts!',
                style: Theme.of(context).textTheme.bodyMedium
                    ?.copyWith(color: AppColors.textMuted),
              ),
            ],
          ),
        ),
      );
    }

    return ListView.separated(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: comments.length,
      separatorBuilder: (_, _) => const SizedBox(height: 16),
      itemBuilder: (context, index) {
        final comment = comments[index];
        return _CommentTile(
          comment: comment,
          authService: authService,
          communityService: communityService,
          onReply: () => setState(() => _replyingToCommentId = comment.id),
        );
      },
    );
  }

  Widget _CommentTile({
    required Comment comment,
    required AuthService authService,
    required CommunityService communityService,
    required VoidCallback onReply,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 16,
                backgroundColor: AppColors.primary.withValues(alpha: 0.1),
                backgroundImage: comment.authorAvatarUrl != null
                    ? NetworkImage(comment.authorAvatarUrl!)
                    : null,
                child: comment.authorAvatarUrl == null
                    ? Text(
                        comment.authorName?.isNotEmpty == true
                            ? comment.authorName![0].toUpperCase()
                            : '?',
                        style: TextStyle(
                          color: AppColors.primary,
                          fontWeight: FontWeight.w700,
                          fontSize: 12,
                        ),
                      )
                    : null,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      comment.authorName ?? 'Unknown',
                      style: Theme.of(context).textTheme.labelLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    Text(
                      _formatDate(comment.createdAt),
                      style: Theme.of(context).textTheme.labelSmall
                          ?.copyWith(color: AppColors.textMuted),
                    ),
                  ],
                ),
              ),
              if (comment.isEdited)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceMuted,
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    'Edited',
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: AppColors.textMuted,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            comment.content,
            style: Theme.of(context).textTheme.bodyMedium
                ?.copyWith(color: AppColors.textSecondary, height: 1.6),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              _ActionButton(
                icon: comment.isLikedByCurrentUser ?? false
                    ? Icons.thumb_up_rounded
                    : Icons.thumb_up_outlined,
                label: '${comment.likeCount ?? 0}',
                isActive: comment.isLikedByCurrentUser ?? false,
                compact: true,
                onTap: () => communityService.toggleLikeComment(comment.id),
              ),
              const SizedBox(width: 8),
              TextButton(
                onPressed: onReply,
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                child: Text(
                  'Reply',
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: AppColors.primary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              if (authService.currentUser?.id == comment.authorId) ...[
                const Spacer(),
                TextButton(
                  onPressed: () => _showEditCommentDialog(context, comment),
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  child: Text(
                    'Edit',
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: AppColors.textMuted,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                TextButton(
                  onPressed: () => _confirmDeleteComment(context, comment),
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    foregroundColor: AppColors.danger,
                  ),
                  child: Text(
                    'Delete',
                    style: Theme.of(context).textTheme.labelSmall
                        ?.copyWith(fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ],
          ),
          // Replies
          if (comment.replies != null && comment.replies!.isNotEmpty) ...[
            const SizedBox(height: 12),
            Container(
              margin: const EdgeInsets.only(left: 48),
              child: Column(
                children: comment.replies!.map((reply) {
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: _CommentTile(
                      comment: reply,
                      authService: authService,
                      communityService: communityService,
                      onReply: () =>
                          setState(() => _replyingToCommentId = reply.id),
                    ),
                  );
                }).toList(),
              ),
            ),
          ],
        ],
      ),
    );
  }

  void _showEditArticleDialog(BuildContext context, Article article) {
    // Implementation
  }

  void _confirmDeleteArticle(BuildContext context, Article article) {
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Article'),
        content: const Text(
          'Are you sure you want to delete this article? This action cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () async {
              Navigator.of(context).pop();
              // Delete article via service
              if (mounted) Navigator.of(context).pop(); // Go back to articles
            },
            style: FilledButton.styleFrom(backgroundColor: AppColors.danger),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }

  void _showEditCommentDialog(BuildContext context, Comment comment) {
    // Implementation
  }

  void _confirmDeleteComment(BuildContext context, Comment comment) {
    // Implementation
  }

  void _showReportDialog(BuildContext context, Article article) {
    final reasonController = TextEditingController();
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Report Article'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Why are you reporting this article?',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: 16),
            TextField(
              controller: reasonController,
              maxLines: 4,
              decoration: const InputDecoration(
                hintText: 'Describe the issue...',
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              Navigator.of(context).pop();
              // Submit report
            },
            style: FilledButton.styleFrom(backgroundColor: AppColors.danger),
            child: const Text('Submit Report'),
          ),
        ],
      ),
    );
  }

  String _formatDate(DateTime date) {
    final now = DateTime.now();
    final difference = now.difference(date);

    if (difference.inDays > 0) {
      return '${difference.inDays}d ago';
    } else if (difference.inHours > 0) {
      return '${difference.inHours}h ago';
    } else if (difference.inMinutes > 0) {
      return '${difference.inMinutes}m ago';
    } else {
      return 'Just now';
    }
  }
}

class _StatChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color? color;

  const _StatChip({required this.icon, required this.label, this.color});

  @override
  Widget build(BuildContext context) {
    final c = color ?? AppColors.textMuted;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: c),
        const SizedBox(width: 6),
        Text(
          label,
          style: Theme.of(context).textTheme.bodySmall
              ?.copyWith(color: c, fontWeight: FontWeight.w500),
        ),
      ],
    );
  }
}

class _ArticleActionButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool isActive;
  final VoidCallback onTap;

  const _ArticleActionButton({
    required this.icon,
    required this.label,
    required this.isActive,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: isActive
                ? AppColors.primary.withValues(alpha: 0.1)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: isActive ? AppColors.primary : AppColors.border,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                size: 18,
                color: isActive ? AppColors.primary : AppColors.textMuted,
              ),
              const SizedBox(width: 6),
              Text(
                label,
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: isActive ? AppColors.primary : AppColors.textSecondary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final String label;
  final String value;

  const _InfoRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          Text(
            '$label: ',
            style: TextStyle(color: AppColors.textMuted, fontSize: 13),
          ),
          Expanded(
            child: Text(
              value,
              style: TextStyle(
                color: AppColors.textPrimary,
                fontSize: 13,
                fontWeight: FontWeight.w500,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}

class _ShareButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _ShareButton({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: OutlinedButton.icon(
        icon: Icon(icon, size: 18),
        label: Text(label, style: const TextStyle(fontSize: 13)),
        onPressed: onTap,
        style: OutlinedButton.styleFrom(
          padding: const EdgeInsets.symmetric(vertical: 10),
          minimumSize: Size.zero,
        ),
      ),
    );
  }
}

class _ActionButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool isActive;
  final bool compact;
  final VoidCallback onTap;

  const _ActionButton({
    required this.icon,
    required this.label,
    required this.isActive,
    required this.onTap,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          padding: EdgeInsets.symmetric(
            horizontal: compact ? 8 : 12,
            vertical: compact ? 6 : 8,
          ),
          decoration: BoxDecoration(
            color: isActive
                ? AppColors.primary.withValues(alpha: 0.1)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: isActive ? AppColors.primary : AppColors.border,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                size: compact ? 16 : 18,
                color: isActive ? AppColors.primary : AppColors.textMuted,
              ),
              const SizedBox(width: 6),
              Text(
                label,
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: isActive ? AppColors.primary : AppColors.textSecondary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Simple markdown-like article body renderer
class _ArticleBody extends StatelessWidget {
  final String content;

  const _ArticleBody({required this.content});

  @override
  Widget build(BuildContext context) {
    // Simple paragraph-based rendering
    final paragraphs = content
        .split('\n\n')
        .where((p) => p.trim().isNotEmpty)
        .toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: paragraphs.map((paragraph) {
        final trimmed = paragraph.trim();

        // Headers
        if (trimmed.startsWith('# ')) {
          return Padding(
            padding: const EdgeInsets.only(top: 24, bottom: 12),
            child: Text(
              trimmed.substring(2),
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                fontWeight: FontWeight.w800,
                color: AppColors.textPrimary,
              ),
            ),
          );
        }
        if (trimmed.startsWith('## ')) {
          return Padding(
            padding: const EdgeInsets.only(top: 20, bottom: 10),
            child: Text(
              trimmed.substring(3),
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
          );
        }
        if (trimmed.startsWith('### ')) {
          return Padding(
            padding: const EdgeInsets.only(top: 16, bottom: 8),
            child: Text(
              trimmed.substring(4),
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
          );
        }

        // Code blocks
        if (trimmed.startsWith('```')) {
          return Container(
            margin: const EdgeInsets.symmetric(vertical: 12),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.primaryDark,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              trimmed.replaceAll('```', ''),
              style: Theme.of(context).textTheme.bodyMedium
                  ?.copyWith(color: Colors.white, fontFamily: 'monospace'),
            ),
          );
        }

        // Inline code
        if (trimmed.startsWith('`') && trimmed.endsWith('`')) {
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: AppColors.surfaceMuted,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: AppColors.border),
              ),
              child: Text(
                trimmed.replaceAll('`', ''),
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  fontFamily: 'monospace',
                  color: AppColors.primary,
                ),
              ),
            ),
          );
        }

        // Lists
        if (trimmed.startsWith('- ') || trimmed.startsWith('* ')) {
          return Padding(
            padding: const EdgeInsets.only(left: 16, bottom: 8),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  '• ',
                  style: TextStyle(
                    fontSize: 16,
                    color: AppColors.textSecondary,
                  ),
                ),
                Expanded(
                  child: Text(
                    trimmed.substring(2),
                    style: Theme.of(context).textTheme.bodyLarge
                        ?.copyWith(color: AppColors.textSecondary, height: 1.7),
                  ),
                ),
              ],
            ),
          );
        }

        // Numbered lists
        if (RegExp(r'^\d+\.\s').hasMatch(trimmed)) {
          final match = RegExp(r'^(\d+)\.\s(.*)').firstMatch(trimmed)!;
          return Padding(
            padding: const EdgeInsets.only(left: 16, bottom: 8),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${match.group(1)}. ',
                  style: TextStyle(
                    fontSize: 16,
                    color: AppColors.textSecondary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Expanded(
                  child: Text(
                    match.group(2)!,
                    style: Theme.of(context).textTheme.bodyLarge
                        ?.copyWith(color: AppColors.textSecondary, height: 1.7),
                  ),
                ),
              ],
            ),
          );
        }

        // Blockquote
        if (trimmed.startsWith('> ')) {
          return Container(
            margin: const EdgeInsets.symmetric(vertical: 8),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: AppColors.surfaceMuted,
              borderRadius: BorderRadius.circular(8),
              border: Border(
                left: BorderSide(color: AppColors.primary, width: 4),
              ),
            ),
            child: Text(
              trimmed.substring(2),
              style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                color: AppColors.textSecondary,
                height: 1.7,
                fontStyle: FontStyle.italic,
              ),
            ),
          );
        }

        // Regular paragraph
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Text(
            _parseInlineFormatting(trimmed),
            style: Theme.of(context).textTheme.bodyLarge
                ?.copyWith(color: AppColors.textSecondary, height: 1.7),
          ),
        );
      }).toList(),
    );
  }

  String _parseInlineFormatting(String text) {
    // Handle **bold** and *italic*
    return text
        .replaceAllMapped(RegExp(r'\*\*(.+?)\*\*'), (m) => m.group(1)!)
        .replaceAllMapped(RegExp(r'\*(.+?)\*'), (m) => m.group(1)!);
  }
}
