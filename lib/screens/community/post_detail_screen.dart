import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../models/community.dart';
import '../../../services/community_service.dart';
import '../../../services/auth_service.dart';
import '../../../theme.dart';
import '../../../widgets/site_scaffold.dart';
import '../../../widgets/responsive.dart';
import '../../../widgets/buttons.dart';

class PostDetailScreen extends StatefulWidget {
  final String postId;

  const PostDetailScreen({super.key, required this.postId});

  @override
  State<PostDetailScreen> createState() => _PostDetailScreenState();
}

class _PostDetailScreenState extends State<PostDetailScreen> {
  Post? _post;
  final _commentController = TextEditingController();
  String? _replyingToCommentId;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadPost();
    });
  }

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  Future<void> _loadPost() async {
    final communityService = context.read<CommunityService>();
    final loaded = await communityService.loadPost(widget.postId);
    if (loaded != null) {
      _post = loaded;
      await communityService.loadComments(widget.postId);
    }
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return Consumer2<CommunityService, AuthService>(
      builder: (context, communityService, authService, _) {
        if (_post == null) {
          return SiteScaffold(
            currentPath: '/post/${widget.postId}',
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
          currentPath: '/post/${widget.postId}',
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
        _buildPostCard(context, _post!, authService),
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
              _buildPostCard(context, _post!, authService),
              const SizedBox(height: 24),
              _buildCommentsSection(context, communityService, authService),
            ],
          ),
        ),
        const SizedBox(width: 32),
        SizedBox(
          width: 320,
          child: _buildSidebar(context, _post!, authService),
        ),
      ],
    );
  }

  Widget _buildPostCard(
    BuildContext context,
    Post post,
    AuthService authService,
  ) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
        boxShadow: AppTheme.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Row(
            children: [
              CircleAvatar(
                radius: 24,
                backgroundColor: AppColors.primary.withValues(alpha: 0.1),
                backgroundImage: post.authorAvatarUrl != null
                    ? NetworkImage(post.authorAvatarUrl!)
                    : null,
                child: post.authorAvatarUrl == null
                    ? Text(
                        post.authorName?.isNotEmpty == true
                            ? post.authorName![0].toUpperCase()
                            : '?',
                        style: TextStyle(
                          color: AppColors.primary,
                          fontWeight: FontWeight.w700,
                          fontSize: 18,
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
                      post.authorName ?? 'Unknown',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    Text(
                      _formatDate(post.createdAt),
                      style: Theme.of(context).textTheme.bodySmall
                          ?.copyWith(color: AppColors.textMuted),
                    ),
                  ],
                ),
              ),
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
                      post.category.icon,
                      size: 14,
                      color: AppColors.primary,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      post.category.displayName,
                      style: Theme.of(context).textTheme.labelMedium?.copyWith(
                        color: AppColors.primary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),

          // Title
          Text(
            post.title,
            style: Theme.of(context).textTheme.headlineMedium?.copyWith(
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 16),

          // Content
          Text(
            post.content,
            style: Theme.of(context).textTheme.bodyLarge
                ?.copyWith(color: AppColors.textSecondary, height: 1.7),
          ),

          // Images
          if (post.images.isNotEmpty) ...[
            const SizedBox(height: 20),
            _buildImagesGrid(context, post.images),
          ],

          // Attachments
          if (post.attachments.isNotEmpty) ...[
            const SizedBox(height: 20),
            _buildAttachments(context, post.attachments),
          ],

          const SizedBox(height: 24),

          // Actions
          Row(
            children: [
              _ActionButton(
                icon: post.isLikedByCurrentUser ?? false
                    ? Icons.thumb_up_rounded
                    : Icons.thumb_up_outlined,
                label: '${post.likeCount ?? 0}',
                isActive: post.isLikedByCurrentUser ?? false,
                onTap: () => context.read<CommunityService>().toggleLikePost(post.id),
              ),
              const SizedBox(width: 16),
              _ActionButton(
                icon: Icons.chat_bubble_outline_rounded,
                label: '${post.commentCount ?? 0}',
                isActive: false,
                onTap: () {},
              ),
              const SizedBox(width: 16),
              _ActionButton(
                icon: post.isBookmarkedByCurrentUser ?? false
                    ? Icons.bookmark_rounded
                    : Icons.bookmark_outline_rounded,
                label: 'Save',
                isActive: post.isBookmarkedByCurrentUser ?? false,
                onTap: () async {
                  await context.read<CommunityService>().toggleBookmark(
                    userId: authService.currentUser!.id,
                    postId: post.id,
                  );
                  await _loadPost();
                },
              ),
              const Spacer(),
              if (authService.currentUser?.id == post.authorId) ...[
                TextButton.icon(
                  icon: const Icon(Icons.edit_outlined, size: 18),
                  label: const Text('Edit'),
                  onPressed: () => _showEditPostDialog(context, post),
                ),
                const SizedBox(width: 8),
                TextButton.icon(
                  icon: const Icon(Icons.delete_outlined, size: 18),
                  label: const Text('Delete'),
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.danger,
                  ),
                  onPressed: () => _confirmDeletePost(context, post),
                ),
              ],
            ],
          ),
        ],
      ),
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
              'Comments (${_post!.commentCount ?? 0})',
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
                                postId: _post!.id,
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
        _buildCommentsList(context, communityService.comments, authService),
      ],
    );
  }

  Widget _buildCommentsList(
    BuildContext context,
    List<Comment> comments,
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
        final cs = context.read<CommunityService>();
        return _CommentTile(
          comment: comment,
          authService: authService,
          communityService: cs,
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

  Widget _buildSidebar(
    BuildContext context,
    Post post,
    AuthService authService,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Post info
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
                'Post Info',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 16),
              _InfoRow(label: 'Views', value: '${post.viewCount}'),
              _InfoRow(label: 'Likes', value: '${post.likeCount ?? 0}'),
              _InfoRow(label: 'Comments', value: '${post.commentCount ?? 0}'),
              _InfoRow(label: 'Category', value: post.category.displayName),
              _InfoRow(label: 'Posted', value: _formatDate(post.createdAt)),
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
            authService.currentUser!.id != post.authorId)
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
                  label: const Text('Report Post'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.danger,
                    side: BorderSide(color: AppColors.danger),
                  ),
                  onPressed: () => _showReportDialog(context, post),
                ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _buildImagesGrid(BuildContext context, List<String> images) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isMobile = constraints.maxWidth < 600;
        final crossAxisCount = isMobile ? 1 : 2;

        return GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: crossAxisCount,
            childAspectRatio: 16 / 9,
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
          ),
          itemCount: images.length.clamp(0, 4),
          itemBuilder: (context, index) {
            final imageUrl = images[index];
            return ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Image.network(
                imageUrl,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => Container(
                  color: AppColors.surfaceMuted,
                  child: Icon(
                    Icons.broken_image,
                    color: AppColors.textMuted,
                    size: 48,
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildAttachments(BuildContext context, List<String> attachments) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Attachments',
          style: Theme.of(context).textTheme.titleSmall?.copyWith(
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 12),
        ...attachments.map((url) {
          return Container(
            margin: const EdgeInsets.only(bottom: 8),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.surfaceMuted,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppColors.border),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.attach_file_rounded,
                  color: AppColors.primary,
                  size: 20,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    url.split('/').last,
                    style: Theme.of(context).textTheme.bodyMedium
                        ?.copyWith(color: AppColors.textSecondary),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                IconButton(
                  icon: Icon(
                    Icons.open_in_new_rounded,
                    color: AppColors.primary,
                    size: 18,
                  ),
                  onPressed: () {},
                ),
              ],
            ),
          );
        }),
      ],
    );
  }

  Widget _InfoRow({required String label, required String value}) {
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

  Widget _ShareButton({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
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

  void _showEditPostDialog(BuildContext context, Post post) {
    // Implementation for edit dialog
  }

  void _confirmDeletePost(BuildContext context, Post post) {
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Post'),
        content: const Text(
          'Are you sure you want to delete this post? This action cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () async {
              Navigator.of(context).pop();
              await context.read<CommunityService>().deletePost(post.id);
              if (mounted) Navigator.of(context).pop(); // Go back to community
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

  void _showReportDialog(BuildContext context, Post post) {
    final reasonController = TextEditingController();
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Report Post'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Why are you reporting this post?',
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
}

class _ActionButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool isActive;
  final bool compact;
  final VoidCallback onTap;
  final Color? activeColor;

  const _ActionButton({
    required this.icon,
    required this.label,
    required this.isActive,
    required this.onTap,
    this.compact = false,
  }) : activeColor = null;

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
                ? (activeColor ?? AppColors.primary).withValues(alpha: 0.1)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: isActive
                  ? (activeColor ?? AppColors.primary)
                  : AppColors.border,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                size: compact ? 16 : 18,
                color: isActive
                    ? (activeColor ?? AppColors.primary)
                    : AppColors.textMuted,
              ),
              const SizedBox(width: 6),
              Text(
                label,
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: isActive
                      ? (activeColor ?? AppColors.primary)
                      : AppColors.textSecondary,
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
