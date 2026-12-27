import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../models/community.dart';
import '../../../services/community_service.dart';
import '../../../services/auth_service.dart';
import '../../../theme.dart';
import '../../../utils/attachment_mime.dart';
import '../../../utils/navigation.dart';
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
  bool _isLoading = true;
  bool _notFound = false;
  bool _commentsLoading = true;
  String? _commentsError;
  bool _submittingComment = false;
  String? _replyingToCommentId;
  final Set<String> _actionInProgress = {};

  final _commentController = TextEditingController();
  final _commentFocusNode = FocusNode();
  final _commentsKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadData();
    });
  }

  @override
  void dispose() {
    _commentController.dispose();
    _commentFocusNode.dispose();
    super.dispose();
  }

  // ===== DATA =====

  Future<void> _loadData() async {
    final communityService = context.read<CommunityService>();
    if (mounted) {
      setState(() {
        _isLoading = true;
        _notFound = false;
        _commentsLoading = true;
        _commentsError = null;
      });
    }

    final loaded = await communityService.loadArticle(widget.slug);
    if (!mounted) return;
    if (loaded == null) {
      setState(() {
        _article = null;
        _isLoading = false;
        _notFound = true;
        _commentsLoading = false;
      });
      return;
    }

    setState(() {
      _article = loaded;
      _isLoading = false;
      _notFound = false;
    });
    await _reloadComments();
  }

  Future<void> _refreshArticle() async {
    final refreshed = await context.read<CommunityService>().loadArticle(
      widget.slug,
    );
    if (!mounted) return;
    if (refreshed != null) {
      setState(() => _article = refreshed);
    }
  }

  Future<void> _reloadComments({bool showLoader = false}) async {
    final article = _article;
    if (article == null) return;
    final communityService = context.read<CommunityService>();
    if (showLoader && mounted) {
      setState(() {
        _commentsLoading = true;
        _commentsError = null;
      });
    }

    await communityService.loadArticleComments(article.id);
    if (!mounted) return;

    final comments = communityService.comments;
    final failed = comments.isEmpty && communityService.errorMessage != null;
    setState(() {
      _commentsLoading = false;
      _commentsError = failed
          ? 'Comments could not be loaded right now. Please try again.'
          : null;
    });
    await _refreshArticle();
  }

  // ===== HELPERS =====

  void _showSnack(SnackBar snack) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(snack);
  }

  void _promptSignIn(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          backgroundColor: AppColors.navy,
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 5),
          content: Text(
            message,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w600,
            ),
          ),
          action: SnackBarAction(
            label: 'Sign in',
            textColor: AppColors.accentSoft,
            onPressed: () {
              if (mounted) Navigator.of(context).pushNamed('/login');
            },
          ),
        ),
      );
  }

  Future<void> _runAction(String key, Future<void> Function() action) async {
    if (_actionInProgress.contains(key)) return;
    setState(() => _actionInProgress.add(key));
    try {
      await action();
    } finally {
      if (mounted) setState(() => _actionInProgress.remove(key));
    }
  }

  int _displayCommentCount(Article article, List<Comment> comments) {
    final counted = article.commentCount ?? 0;
    final loaded = comments.fold<int>(
      0,
      (sum, comment) => sum + 1 + (comment.replies?.length ?? 0),
    );
    return counted > loaded ? counted : loaded;
  }

  // ===== SHARING =====

  String _articleShareUrl(Article article) {
    final base = Uri.base;
    final host = base.host;
    if (host == 'localhost' || host == '127.0.0.1') {
      return 'https://thuon09.github.io/telecommunication-club/article/${article.slug}';
    }

    var path = base.path;
    final markerIndex = path.indexOf('/article/');
    if (markerIndex >= 0) {
      path = path.substring(0, markerIndex);
    }
    while (path.endsWith('/')) {
      path = path.substring(0, path.length - 1);
    }
    if (path.isEmpty) {
      return '${base.origin}/article/${article.slug}';
    }
    return '${base.origin}$path/article/${article.slug}';
  }

  Future<bool> _launchExternal(Uri uri) async {
    try {
      if (await launchUrl(uri, mode: LaunchMode.externalApplication)) {
        return true;
      }
    } catch (e) {
      debugPrint('External launch failed: $e');
    }
    try {
      return await launchUrl(uri, mode: LaunchMode.platformDefault);
    } catch (e) {
      debugPrint('Default launch failed: $e');
      return false;
    }
  }

  Future<void> _copyLink(Article article) async {
    final url = _articleShareUrl(article);
    try {
      await Clipboard.setData(ClipboardData(text: url));
    } catch (e) {
      if (mounted) {
        _showSnack(errorSnackBar('Could not copy the link: $e'));
      }
      return;
    }
    if (!mounted) return;
    _showSnack(successSnackBar('Link copied to clipboard'));
  }

  Future<void> _launchShareTarget(Uri uri) async {
    final opened = await _launchExternal(uri);
    if (!opened && mounted) {
      _showSnack(
        errorSnackBar(
          'Could not open the share target. Copy the link instead.',
        ),
      );
    }
  }

  Future<void> _showShareDialog(Article article) async {
    final url = _articleShareUrl(article);
    final title = article.title;
    final targets = <_ShareTarget>[
      _ShareTarget(
        icon: Icons.chat_rounded,
        label: 'WhatsApp',
        color: const Color(0xFF25D366),
        uri: Uri.parse(
          'https://wa.me/?text=${Uri.encodeComponent('$title\n$url')}',
        ),
      ),
      _ShareTarget(
        icon: Icons.send_rounded,
        label: 'Telegram',
        color: const Color(0xFF229ED9),
        uri: Uri.parse(
          'https://t.me/share/url?url=${Uri.encodeComponent(url)}&text=${Uri.encodeComponent(title)}',
        ),
      ),
      _ShareTarget(
        icon: Icons.facebook_rounded,
        label: 'Facebook',
        color: const Color(0xFF1877F2),
        uri: Uri.parse(
          'https://www.facebook.com/sharer/sharer.php?u=${Uri.encodeComponent(url)}',
        ),
      ),
      _ShareTarget(
        icon: Icons.close_rounded,
        label: 'X (Twitter)',
        color: Colors.black,
        uri: Uri.parse(
          'https://twitter.com/intent/tweet?text=${Uri.encodeComponent(title)}&url=${Uri.encodeComponent(url)}',
        ),
      ),
      _ShareTarget(
        icon: Icons.email_outlined,
        label: 'Email',
        color: AppColors.primary,
        uri: Uri.parse(
          'mailto:?subject=${Uri.encodeComponent(title)}&body=${Uri.encodeComponent('$title\n\n$url')}',
        ),
      ),
    ];

    await showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return Dialog(
          backgroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          insetPadding: const EdgeInsets.symmetric(
            horizontal: 20,
            vertical: 32,
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 460),
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Share this article',
                          style: Theme.of(dialogContext).textTheme.titleLarge
                              ?.copyWith(
                                fontWeight: FontWeight.w800,
                                color: AppColors.textPrimary,
                              ),
                        ),
                      ),
                      IconButton(
                        tooltip: 'Close',
                        icon: const Icon(Icons.close_rounded),
                        onPressed: () => Navigator.of(dialogContext).pop(),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(dialogContext).textTheme.bodyMedium
                        ?.copyWith(color: AppColors.textSecondary),
                  ),
                  const SizedBox(height: 12),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceMuted,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: SelectableText(
                      url,
                      style: Theme.of(dialogContext).textTheme.bodySmall
                          ?.copyWith(color: AppColors.textPrimary),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Flexible(
                    child: SingleChildScrollView(
                      child: Column(
                        children: [
                          ListTile(
                            contentPadding: EdgeInsets.zero,
                            leading: CircleAvatar(
                              backgroundColor: AppColors.primary.withValues(
                                alpha: 0.1,
                              ),
                              child: const Icon(
                                Icons.link_rounded,
                                color: AppColors.primary,
                              ),
                            ),
                            title: const Text('Copy link'),
                            subtitle: const Text('Copy the article URL'),
                            onTap: () async {
                              Navigator.of(dialogContext).pop();
                              await _copyLink(article);
                            },
                          ),
                          ...targets.map(
                            (target) => ListTile(
                              contentPadding: EdgeInsets.zero,
                              leading: CircleAvatar(
                                backgroundColor: target.color.withValues(
                                  alpha: 0.12,
                                ),
                                child: Icon(target.icon, color: target.color),
                              ),
                              title: Text(target.label),
                              onTap: () {
                                Navigator.of(dialogContext).pop();
                                _launchShareTarget(target.uri);
                              },
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  // ===== ARTICLE ACTIONS =====

  Future<void> _toggleLike() async {
    final article = _article;
    if (article == null) return;
    final auth = context.read<AuthService>();
    if (!auth.isAuthenticated) {
      _promptSignIn('Sign in to like this article.');
      return;
    }
    final communityService = context.read<CommunityService>();
    final ok = await communityService.toggleLikeArticle(article.id);
    if (!mounted) return;
    if (!ok) {
      _showSnack(errorSnackBar('Could not update like. Please try again.'));
      return;
    }
    await _refreshArticle();
  }

  Future<void> _toggleBookmark() async {
    final article = _article;
    if (article == null) return;
    final auth = context.read<AuthService>();
    final user = auth.currentUser;
    if (user == null) {
      _promptSignIn('Sign in to save articles to your bookmarks.');
      return;
    }
    final wasBookmarked = article.isBookmarkedByCurrentUser ?? false;
    final communityService = context.read<CommunityService>();
    await communityService.toggleBookmark(
      userId: user.id,
      articleId: article.id,
    );
    if (!mounted) return;
    await _refreshArticle();
    if (!mounted) return;
    final isNow = _article?.isBookmarkedByCurrentUser ?? false;
    if (isNow == wasBookmarked) {
      _showSnack(errorSnackBar('Could not update bookmark. Please try again.'));
      return;
    }
    _showSnack(
      SnackBar(
        backgroundColor: AppColors.primary,
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 2),
        content: Text(
          isNow
              ? 'Article saved to your bookmarks.'
              : 'Article removed from your bookmarks.',
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }

  Future<void> _rateArticle(int rating) async {
    final article = _article;
    if (article == null) return;
    final auth = context.read<AuthService>();
    if (!auth.isAuthenticated) {
      _promptSignIn('Sign in to rate this article.');
      return;
    }
    final communityService = context.read<CommunityService>();
    final ok = await communityService.rateArticle(article.id, rating);
    if (!mounted) return;
    if (!ok) {
      _showSnack(
        errorSnackBar('Could not save your rating. Please try again.'),
      );
      return;
    }
    await _refreshArticle();
    if (!mounted) return;
    _showSnack(
      successSnackBar(
        'Thanks! You rated this article $rating star${rating == 1 ? '' : 's'}.',
      ),
    );
  }

  Future<void> _submitComment() async {
    if (_submittingComment) return;
    final article = _article;
    if (article == null) return;
    final auth = context.read<AuthService>();
    if (!auth.isAuthenticated) {
      _promptSignIn('Sign in to join the discussion.');
      return;
    }
    final content = _commentController.text.trim();
    if (content.isEmpty) {
      _showSnack(errorSnackBar('Please write a comment first.'));
      return;
    }

    setState(() => _submittingComment = true);
    final parentId = _replyingToCommentId;
    final communityService = context.read<CommunityService>();
    final created = await communityService.createArticleComment(
      articleId: article.id,
      content: content,
      parentId: parentId,
    );
    if (!mounted) return;
    setState(() => _submittingComment = false);
    if (created == null) {
      _showSnack(
        errorSnackBar(
          communityService.errorMessage ?? 'Failed to post comment.',
        ),
      );
      return;
    }

    _commentController.clear();
    setState(() => _replyingToCommentId = null);
    _showSnack(
      successSnackBar(parentId == null ? 'Comment posted.' : 'Reply posted.'),
    );
    await _reloadComments();
    if (mounted) setState(() {});
  }

  Future<void> _toggleCommentLike(Comment comment) async {
    final communityService = context.read<CommunityService>();
    final ok = await communityService.toggleLikeComment(comment.id);
    if (!mounted) return;
    if (!ok) {
      _showSnack(
        errorSnackBar(
          'Could not update like on this comment. Please try again.',
        ),
      );
    }
  }

  Future<void> _editComment(Comment comment) async {
    final communityService = context.read<CommunityService>();
    final saved = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) =>
          _CommentEditDialog(comment: comment, service: communityService),
    );
    if (saved == true && mounted) {
      _showSnack(successSnackBar('Comment updated.'));
    }
  }

  Future<void> _deleteComment(Comment comment) async {
    final hasReplies = comment.replies?.isNotEmpty ?? false;
    final confirmed = await _confirmDialog(
      title: 'Delete Comment',
      message:
          'Delete this comment${hasReplies ? ' and its replies' : ''}? This cannot be undone.',
    );
    if (!confirmed || !mounted) return;

    final communityService = context.read<CommunityService>();
    final ok = await communityService.deleteComment(comment.id);
    if (!mounted) return;
    if (!ok) {
      _showSnack(
        errorSnackBar(
          communityService.errorMessage ?? 'Failed to delete comment.',
        ),
      );
      return;
    }
    if (_replyingToCommentId == comment.id) {
      setState(() => _replyingToCommentId = null);
    }
    _showSnack(successSnackBar('Comment deleted.'));
    await _reloadComments();
  }

  Future<void> _editArticle() async {
    final article = _article;
    if (article == null) return;
    final communityService = context.read<CommunityService>();
    final saved = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) =>
          _EditArticleDialog(article: article, service: communityService),
    );
    if (saved != true || !mounted) return;
    await _refreshArticle();
    if (!mounted) return;
    _showSnack(successSnackBar('Article updated.'));
  }

  Future<void> _confirmDeleteArticle() async {
    final article = _article;
    if (article == null) return;
    final confirmed = await _confirmDialog(
      title: 'Delete Article',
      message:
          'Delete "${article.title}"? Any uploaded attachments will also be removed. This cannot be undone.',
    );
    if (!confirmed || !mounted) return;

    final communityService = context.read<CommunityService>();
    final ok = await communityService.deleteArticle(article.id);
    if (!mounted) return;
    if (!ok) {
      _showSnack(
        errorSnackBar(
          communityService.errorMessage ?? 'Failed to delete article.',
        ),
      );
      return;
    }
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(successSnackBar('Article deleted.'));
    Navigator.of(
      context,
    ).pushNamedAndRemoveUntil('/articles', (route) => false);
  }

  Future<void> _reportArticle() async {
    final article = _article;
    if (article == null) return;
    final auth = context.read<AuthService>();
    if (!auth.isAuthenticated) {
      _promptSignIn('Sign in to report content.');
      return;
    }
    final communityService = context.read<CommunityService>();
    final submitted = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _ReportArticleDialog(
        articleId: article.id,
        service: communityService,
      ),
    );
    if (submitted == true && mounted) {
      _showSnack(
        successSnackBar('Report submitted. Thank you for letting us know.'),
      );
    }
  }

  Future<bool> _confirmDialog({
    required String title,
    required String message,
    String confirmLabel = 'Delete',
  }) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton.icon(
            style: FilledButton.styleFrom(backgroundColor: AppColors.danger),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            icon: const Icon(Icons.delete_outline_rounded, size: 18),
            label: Text(confirmLabel),
          ),
        ],
      ),
    );
    return result ?? false;
  }

  // ===== ATTACHMENTS =====

  IconData _attachmentIcon(ArticleAttachment attachment) {
    switch (attachment.extension) {
      case 'pdf':
        return Icons.picture_as_pdf_rounded;
      case 'ppt':
      case 'pptx':
        return Icons.slideshow_rounded;
      case 'doc':
      case 'docx':
        return Icons.description_rounded;
      case 'xls':
      case 'xlsx':
      case 'csv':
        return Icons.table_chart_rounded;
      case 'png':
      case 'jpg':
      case 'jpeg':
      case 'gif':
      case 'webp':
      case 'svg':
      case 'bmp':
        return Icons.image_rounded;
      case 'zip':
      case 'rar':
      case '7z':
      case 'tar':
      case 'gz':
        return Icons.folder_zip_rounded;
      case 'mp4':
      case 'webm':
      case 'mov':
      case 'avi':
      case 'mkv':
        return Icons.video_library_rounded;
      case 'mp3':
      case 'wav':
      case 'ogg':
      case 'm4a':
        return Icons.audiotrack_rounded;
      case 'dart':
      case 'py':
      case 'js':
      case 'ts':
      case 'java':
      case 'c':
      case 'cpp':
      case 'html':
      case 'css':
      case 'json':
        return Icons.code_rounded;
      default:
        return Icons.insert_drive_file_rounded;
    }
  }

  Future<void> _openAttachment(ArticleAttachment attachment) async {
    final uri = Uri.tryParse(attachment.url);
    if (uri == null || !(uri.scheme == 'http' || uri.scheme == 'https')) {
      _showSnack(errorSnackBar('This attachment link is not valid.'));
      return;
    }
    final opened = await _launchExternal(uri);
    if (!opened && mounted) {
      _showSnack(
        errorSnackBar(
          'Could not open "${attachment.name}". Check your connection and try again.',
        ),
      );
    }
  }

  Widget _buildAttachmentsSection(
    BuildContext context,
    List<ArticleAttachment> attachments,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Icon(
              Icons.attach_file_rounded,
              size: 20,
              color: AppColors.primary,
            ),
            const SizedBox(width: 8),
            Text(
              'Attachments (${attachments.length})',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        ...attachments.map(
          (attachment) => Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Material(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              child: InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: () => _openAttachment(attachment),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: AppColors.primary.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Icon(
                          _attachmentIcon(attachment),
                          color: AppColors.primary,
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              attachment.name,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context).textTheme.bodyMedium
                                  ?.copyWith(
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.textPrimary,
                                  ),
                            ),
                            if (attachment.formattedSize.isNotEmpty ||
                                attachment.extension.isNotEmpty)
                              Text(
                                [
                                  if (attachment.extension.isNotEmpty)
                                    attachment.extension.toUpperCase(),
                                  if (attachment.formattedSize.isNotEmpty)
                                    attachment.formattedSize,
                                ].join(' • '),
                                style: Theme.of(context).textTheme.labelSmall
                                    ?.copyWith(color: AppColors.textMuted),
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      const Icon(
                        Icons.open_in_new_rounded,
                        color: AppColors.primary,
                        size: 18,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  // ===== BUILD =====

  @override
  Widget build(BuildContext context) {
    return Consumer2<CommunityService, AuthService>(
      builder: (context, communityService, authService, _) {
        if (_isLoading && _article == null) {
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

        if (_article == null || _notFound) {
          return SiteScaffold(
            currentPath: '/article/${widget.slug}',
            sections: [
              Section(
                top: 80,
                bottom: 100,
                child: ContentWidth(
                  child: Center(
                    child: Column(
                      children: [
                        const Icon(
                          Icons.article_outlined,
                          size: 64,
                          color: AppColors.textMuted,
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'Article not found',
                          style: Theme.of(context).textTheme.headlineSmall
                              ?.copyWith(
                                fontWeight: FontWeight.w700,
                                color: AppColors.textPrimary,
                              ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'This article may have been removed, unpublished, or the link is incorrect.',
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.bodyLarge
                              ?.copyWith(color: AppColors.textSecondary),
                        ),
                        const SizedBox(height: 24),
                        FilledButton.icon(
                          onPressed: () =>
                              Navigator.of(context).pushNamed('/articles'),
                          icon: const Icon(Icons.arrow_back_rounded, size: 18),
                          label: const Text('Browse articles'),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          );
        }

        final article = _article!;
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
                        article,
                        communityService,
                        authService,
                      );
                    }
                    return _buildDesktopLayout(
                      context,
                      article,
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
    Article article,
    CommunityService communityService,
    AuthService authService,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildArticleContent(context, article, authService),
        const SizedBox(height: 24),
        _buildCommentsSection(context, article, communityService, authService),
        const SizedBox(height: 32),
        _buildSidebar(context, article, authService),
      ],
    );
  }

  Widget _buildDesktopLayout(
    BuildContext context,
    Article article,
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
              _buildArticleContent(context, article, authService),
              const SizedBox(height: 24),
              _buildCommentsSection(
                context,
                article,
                communityService,
                authService,
              ),
            ],
          ),
        ),
        const SizedBox(width: 32),
        SizedBox(
          width: 320,
          child: _buildSidebar(context, article, authService),
        ),
      ],
    );
  }

  Widget _buildArticleContent(
    BuildContext context,
    Article article,
    AuthService authService,
  ) {
    final currentUser = authService.currentUser;
    final isOwnArticle =
        currentUser != null && currentUser.id == article.authorId;
    final canManage =
        currentUser != null && (isOwnArticle || (currentUser.isAdmin));
    final totalComments = _displayCommentCount(
      article,
      context.watch<CommunityService>().comments,
    );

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
          if (article.coverImageUrl != null &&
              article.coverImageUrl!.isNotEmpty)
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
              height: 200,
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
                              style: const TextStyle(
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
                    if (!article.isPublished && canManage)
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

                if (article.attachments.isNotEmpty) ...[
                  const SizedBox(height: 32),
                  _buildAttachmentsSection(context, article.attachments),
                ],

                const SizedBox(height: 32),

                // Action buttons
                Wrap(
                  spacing: 12,
                  runSpacing: 10,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    _ArticleActionButton(
                      icon: (article.isLikedByCurrentUser ?? false)
                          ? Icons.thumb_up_rounded
                          : Icons.thumb_up_outlined,
                      label: '${article.likeCount ?? 0}',
                      isActive: article.isLikedByCurrentUser ?? false,
                      onTap: () => _runAction('like', _toggleLike),
                    ),
                    _ArticleActionButton(
                      icon: Icons.chat_bubble_outline_rounded,
                      label: '$totalComments',
                      isActive: false,
                      onTap: _scrollToComments,
                    ),
                    _ArticleActionButton(
                      icon: (article.isBookmarkedByCurrentUser ?? false)
                          ? Icons.bookmark_rounded
                          : Icons.bookmark_outlined,
                      label: (article.isBookmarkedByCurrentUser ?? false)
                          ? 'Saved'
                          : 'Save',
                      isActive: article.isBookmarkedByCurrentUser ?? false,
                      onTap: () => _runAction('bookmark', _toggleBookmark),
                    ),
                    if (canManage) ...[
                      TextButton.icon(
                        icon: const Icon(Icons.edit_outlined, size: 18),
                        label: const Text('Edit'),
                        onPressed: _editArticle,
                      ),
                      TextButton.icon(
                        icon: const Icon(Icons.delete_outlined, size: 18),
                        label: const Text('Delete'),
                        style: TextButton.styleFrom(
                          foregroundColor: AppColors.danger,
                        ),
                        onPressed: _confirmDeleteArticle,
                      ),
                    ],
                  ],
                ),

                // Rating
                if (authService.isAuthenticated) ...[
                  const SizedBox(height: 24),
                  _buildRatingSection(context, article),
                ] else ...[
                  const SizedBox(height: 20),
                  Text(
                    'Sign in to rate this article and save it to your bookmarks.',
                    style: Theme.of(
                      context,
                    ).textTheme.bodySmall?.copyWith(color: AppColors.textMuted),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _scrollToComments() {
    final commentsContext = _commentsKey.currentContext;
    if (commentsContext != null) {
      Scrollable.ensureVisible(
        commentsContext,
        duration: const Duration(milliseconds: 350),
        curve: Curves.easeOut,
      );
    }
  }

  Widget _buildRatingSection(BuildContext context, Article article) {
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
          Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            children: List.generate(5, (index) {
              final starRating = index + 1;
              final isFilled = (article.currentUserRating ?? 0) >= starRating;
              return GestureDetector(
                onTap: () => _runAction(
                  'rate-$starRating',
                  () => _rateArticle(starRating),
                ),
                child: Padding(
                  padding: const EdgeInsets.only(right: 4),
                  child: Icon(
                    isFilled ? Icons.star_rounded : Icons.star_outline_rounded,
                    size: 30,
                    color: isFilled ? Colors.amber[700] : AppColors.textMuted,
                  ),
                ),
              );
            }),
          ),
          if (article.currentUserRating != null) ...[
            const SizedBox(height: 8),
            Text(
              'You rated this ${article.currentUserRating} star${article.currentUserRating! > 1 ? 's' : ''}',
              style: Theme.of(
                context,
              ).textTheme.bodySmall?.copyWith(color: AppColors.textSecondary),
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
                value:
                    '${_displayCommentCount(article, context.watch<CommunityService>().comments)}',
              ),
              if (article.attachments.isNotEmpty)
                _InfoRow(
                  label: 'Attachments',
                  value: '${article.attachments.length}',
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
              const SizedBox(height: 4),
              Text(
                'Share this article with your network',
                style: Theme.of(
                  context,
                ).textTheme.bodySmall?.copyWith(color: AppColors.textMuted),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  _ShareButton(
                    icon: Icons.link_rounded,
                    label: 'Copy Link',
                    onTap: () => _copyLink(article),
                  ),
                  const SizedBox(width: 8),
                  _ShareButton(
                    icon: Icons.share_rounded,
                    label: 'Share',
                    onTap: () => _showShareDialog(article),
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
                  style: Theme.of(
                    context,
                  ).textTheme.bodySmall?.copyWith(color: AppColors.textMuted),
                ),
                const SizedBox(height: 16),
                OutlinedButton.icon(
                  icon: const Icon(Icons.flag_outlined, size: 18),
                  label: const Text('Report Article'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.danger,
                    side: const BorderSide(color: AppColors.danger),
                  ),
                  onPressed: _reportArticle,
                ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _buildCommentsSection(
    BuildContext context,
    Article article,
    CommunityService communityService,
    AuthService authService,
  ) {
    final comments = communityService.comments;
    final totalComments = _displayCommentCount(article, comments);

    return Column(
      key: _commentsKey,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'Comments ($totalComments)',
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
            ),
            if (authService.isAuthenticated)
              Text(
                'Join the discussion',
                style: Theme.of(
                  context,
                ).textTheme.bodyMedium?.copyWith(color: AppColors.textMuted),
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
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (_replyingToCommentId != null) ...[
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.reply_rounded,
                          size: 16,
                          color: AppColors.primary,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          'Writing a reply',
                          style: Theme.of(context).textTheme.labelSmall
                              ?.copyWith(
                                color: AppColors.primary,
                                fontWeight: FontWeight.w700,
                              ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                ],
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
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
                              style: const TextStyle(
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
                        focusNode: _commentFocusNode,
                        enabled: !_submittingComment,
                        decoration: InputDecoration(
                          hintText: _replyingToCommentId != null
                              ? 'Write a reply...'
                              : 'Write a comment...',
                          filled: true,
                          fillColor: Colors.white,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: const BorderSide(
                              color: AppColors.border,
                            ),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: const BorderSide(
                              color: AppColors.border,
                            ),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: const BorderSide(
                              color: AppColors.primary,
                              width: 2,
                            ),
                          ),
                        ),
                        maxLines: 3,
                        minLines: 1,
                        onChanged: (_) => setState(() {}),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    if (_replyingToCommentId != null)
                      TextButton(
                        onPressed: _submittingComment
                            ? null
                            : () => setState(() => _replyingToCommentId = null),
                        child: const Text('Cancel reply'),
                      ),
                    const Spacer(),
                    FilledButton(
                      onPressed:
                          _submittingComment ||
                              _commentController.text.trim().isEmpty
                          ? null
                          : _submitComment,
                      child: _submittingComment
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : Text(
                              _replyingToCommentId != null ? 'Reply' : 'Post',
                            ),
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
                const Icon(
                  Icons.lock_outline,
                  size: 32,
                  color: AppColors.textMuted,
                ),
                const SizedBox(height: 12),
                Text(
                  'Sign in to join the discussion',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 16),
                Wrap(
                  alignment: WrapAlignment.center,
                  spacing: 12,
                  runSpacing: 8,
                  children: [
                    OutlinedButton(
                      onPressed: () =>
                          Navigator.of(context).pushNamed('/login'),
                      child: const Text('Sign In'),
                    ),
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
        _buildCommentsList(context, comments, communityService, authService),
      ],
    );
  }

  Widget _buildCommentsList(
    BuildContext context,
    List<Comment> comments,
    CommunityService communityService,
    AuthService authService,
  ) {
    if (_commentsLoading && comments.isEmpty) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 32),
        child: Center(child: CircularProgressIndicator()),
      );
    }

    if (_commentsError != null && comments.isEmpty) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: AppColors.surfaceMuted,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          children: [
            const Icon(
              Icons.wifi_off_rounded,
              size: 36,
              color: AppColors.textMuted,
            ),
            const SizedBox(height: 12),
            Text(
              _commentsError!,
              textAlign: TextAlign.center,
              style: Theme.of(
                context,
              ).textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: () => _reloadComments(showLoader: true),
              icon: const Icon(Icons.refresh_rounded, size: 18),
              label: const Text('Retry'),
            ),
          ],
        ),
      );
    }

    if (comments.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(48),
          child: Column(
            children: [
              const Icon(
                Icons.chat_bubble_outline_rounded,
                size: 48,
                color: AppColors.textMuted,
              ),
              const SizedBox(height: 16),
              Text(
                'No comments yet',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Be the first to share your thoughts!',
                style: Theme.of(
                  context,
                ).textTheme.bodyMedium?.copyWith(color: AppColors.textMuted),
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
        return _buildCommentTile(
          context,
          comments[index],
          authService,
          communityService,
        );
      },
    );
  }

  Widget _buildCommentTile(
    BuildContext context,
    Comment comment,
    AuthService authService,
    CommunityService communityService, {
    bool isReply = false,
  }) {
    final currentUser = authService.currentUser;
    final isOwnComment =
        currentUser != null && currentUser.id == comment.authorId;
    final isAdmin = currentUser?.isAdmin ?? false;
    final canDelete = isOwnComment || isAdmin;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isReply
            ? AppColors.surfaceMuted.withValues(alpha: 0.6)
            : Colors.white,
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
                        style: const TextStyle(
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
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    Text(
                      _formatDate(comment.createdAt),
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: AppColors.textMuted,
                      ),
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
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: AppColors.textSecondary,
              height: 1.6,
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 4,
            runSpacing: 4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              _ActionButton(
                icon: (comment.isLikedByCurrentUser ?? false)
                    ? Icons.thumb_up_rounded
                    : Icons.thumb_up_outlined,
                label: '${comment.likeCount ?? 0}',
                isActive: comment.isLikedByCurrentUser ?? false,
                compact: true,
                onTap: () {
                  if (!authService.isAuthenticated) {
                    _promptSignIn('Sign in to like comments.');
                    return;
                  }
                  _runAction(
                    'comment-like-${comment.id}',
                    () => _toggleCommentLike(comment),
                  );
                },
              ),
              TextButton(
                onPressed: () {
                  if (!authService.isAuthenticated) {
                    _promptSignIn('Sign in to reply to comments.');
                    return;
                  }
                  setState(() => _replyingToCommentId = comment.id);
                  _scrollToComments();
                  _commentFocusNode.requestFocus();
                },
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
              if (isOwnComment)
                TextButton(
                  onPressed: () => _editComment(comment),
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
              if (canDelete)
                TextButton(
                  onPressed: () => _deleteComment(comment),
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    foregroundColor: AppColors.danger,
                  ),
                  child: Text(
                    'Delete',
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
            ],
          ),
          // Replies
          if (comment.replies != null && comment.replies!.isNotEmpty) ...[
            const SizedBox(height: 12),
            Container(
              margin: EdgeInsets.only(left: isReply ? 0 : 24),
              child: Column(
                children: comment.replies!.map((reply) {
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: _buildCommentTile(
                      context,
                      reply,
                      authService,
                      communityService,
                      isReply: true,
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

// ============================================================================
// EDIT ARTICLE DIALOG
// ============================================================================

class _PendingArticleAttachment {
  final String name;
  final Uint8List bytes;

  const _PendingArticleAttachment({required this.name, required this.bytes});

  String get formattedSize {
    final size = bytes.length;
    if (size < 1024) return '$size B';
    if (size < 1024 * 1024) return '${(size / 1024).toStringAsFixed(1)} KB';
    return '${(size / (1024 * 1024)).toStringAsFixed(1)} MB';
  }
}

class _EditArticleDialog extends StatefulWidget {
  const _EditArticleDialog({required this.article, required this.service});

  final Article article;
  final CommunityService service;

  @override
  State<_EditArticleDialog> createState() => _EditArticleDialogState();
}

class _EditArticleDialogState extends State<_EditArticleDialog> {
  late final TextEditingController _titleController;
  late final TextEditingController _contentController;
  late PostCategory _category;
  late bool _isPublished;
  late List<ArticleAttachment> _existingAttachments;
  final List<_PendingArticleAttachment> _pending = [];
  bool _saving = false;
  String? _error;
  String? _status;

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController(text: widget.article.title);
    _contentController = TextEditingController(text: widget.article.content);
    _category = widget.article.category;
    _isPublished = widget.article.isPublished;
    _existingAttachments = List<ArticleAttachment>.from(
      widget.article.attachments,
    );
  }

  @override
  void dispose() {
    _titleController.dispose();
    _contentController.dispose();
    super.dispose();
  }

  bool _attachmentsDiffer(List<ArticleAttachment> current) {
    final original = widget.article.attachments;
    if (original.length != current.length) return true;
    for (var i = 0; i < original.length; i++) {
      if (original[i].url != current[i].url) return true;
    }
    return false;
  }

  Future<void> _pickFiles() async {
    if (_saving) return;
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.any,
        allowMultiple: true,
        withData: true,
      );
      if (result == null || result.files.isEmpty) return;

      final added = <_PendingArticleAttachment>[];
      final skipped = <String>[];
      for (final file in result.files) {
        final bytes = file.bytes;
        if (bytes == null) {
          skipped.add('${file.name} (could not read file)');
          continue;
        }
        if (bytes.length > CommunityService.maxArticleAttachmentBytes) {
          skipped.add('${file.name} (larger than 50 MB)');
          continue;
        }
        if (resolveArticleAttachmentMimeType(file.name) == null) {
          skipped.add('${file.name} (unsupported file type)');
          continue;
        }
        added.add(_PendingArticleAttachment(name: file.name, bytes: bytes));
      }
      if (!mounted) return;
      setState(() {
        if (added.isNotEmpty) _pending.addAll(added);
        if (skipped.isNotEmpty) {
          _error = 'Skipped: ${skipped.join(', ')}';
        }
      });
    } catch (e) {
      if (mounted) {
        setState(() => _error = 'Could not pick files: $e');
      }
    }
  }

  Future<void> _save() async {
    if (_saving) return;
    if (_titleController.text.trim().isEmpty) {
      setState(() => _error = 'Title is required.');
      return;
    }
    if (_contentController.text.trim().isEmpty) {
      setState(() => _error = 'Article content is required.');
      return;
    }

    setState(() {
      _saving = true;
      _error = null;
      _status = null;
    });

    final uploaded = <ArticleAttachment>[];
    for (var i = 0; i < _pending.length; i++) {
      final pending = _pending[i];
      if (mounted) {
        setState(
          () => _status =
              'Uploading attachment ${i + 1} of ${_pending.length}: ${pending.name}',
        );
      }
      final result = await widget.service.uploadArticleAttachment(
        fileName: pending.name,
        bytes: pending.bytes,
      );
      if (result == null) {
        if (!mounted) return;
        setState(() {
          _saving = false;
          _status = null;
          _error =
              widget.service.errorMessage ??
              'Failed to upload "${pending.name}".';
        });
        return;
      }
      uploaded.add(result);
    }

    final finalAttachments = <ArticleAttachment>[
      ..._existingAttachments,
      ...uploaded,
    ];
    final attachmentsChanged = _attachmentsDiffer(finalAttachments);

    if (mounted) setState(() => _status = 'Saving changes...');
    final ok = await widget.service.updateArticle(
      widget.article.id,
      title: _titleController.text.trim(),
      content: _contentController.text.trim(),
      category: _category,
      isPublished: _isPublished,
      attachments: attachmentsChanged ? finalAttachments : null,
    );
    if (!mounted) return;
    if (ok) {
      Navigator.of(context).pop(true);
    } else {
      setState(() {
        _saving = false;
        _status = null;
        _error = widget.service.errorMessage ?? 'Failed to update article.';
      });
    }
  }

  IconData _iconFor(ArticleAttachment attachment) {
    switch (attachment.extension) {
      case 'pdf':
        return Icons.picture_as_pdf_rounded;
      case 'ppt':
      case 'pptx':
        return Icons.slideshow_rounded;
      case 'png':
      case 'jpg':
      case 'jpeg':
      case 'gif':
      case 'webp':
        return Icons.image_rounded;
      case 'doc':
      case 'docx':
        return Icons.description_rounded;
      case 'zip':
      case 'rar':
      case '7z':
        return Icons.folder_zip_rounded;
      default:
        return Icons.insert_drive_file_rounded;
    }
  }

  @override
  Widget build(BuildContext context) {
    final screenHeight = MediaQuery.sizeOf(context).height;
    return Dialog(
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 32),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: 720,
          maxHeight: screenHeight * 0.88,
        ),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Edit Article',
                          style: Theme.of(context).textTheme.headlineSmall
                              ?.copyWith(
                                fontWeight: FontWeight.w800,
                                color: AppColors.textPrimary,
                              ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Update the text, category, visibility or attachments.',
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(color: AppColors.textMuted),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Close',
                    onPressed: _saving
                        ? null
                        : () => Navigator.of(context).pop(false),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              if (_error != null) ...[
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.danger.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: AppColors.danger.withValues(alpha: 0.3),
                    ),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(
                        Icons.error_outline_rounded,
                        color: AppColors.danger,
                        size: 18,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          _error!,
                          style: const TextStyle(
                            color: AppColors.danger,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
              ],
              if (_status != null) ...[
                Row(
                  children: [
                    const SizedBox(
                      width: 14,
                      height: 14,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        _status!,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: AppColors.primary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
              ],
              Flexible(
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      TextField(
                        controller: _titleController,
                        enabled: !_saving,
                        decoration: const InputDecoration(
                          labelText: 'Title *',
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 16),
                      DropdownButtonFormField<PostCategory>(
                        initialValue: _category,
                        decoration: const InputDecoration(
                          labelText: 'Category',
                          border: OutlineInputBorder(),
                        ),
                        items: PostCategory.values
                            .map(
                              (category) => DropdownMenuItem(
                                value: category,
                                child: Row(
                                  children: [
                                    Icon(
                                      category.icon,
                                      size: 18,
                                      color: AppColors.primary,
                                    ),
                                    const SizedBox(width: 8),
                                    Flexible(
                                      child: Text(
                                        category.displayName,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            )
                            .toList(),
                        onChanged: _saving
                            ? null
                            : (value) {
                                if (value != null) {
                                  setState(() => _category = value);
                                }
                              },
                      ),
                      const SizedBox(height: 16),
                      TextField(
                        controller: _contentController,
                        enabled: !_saving,
                        maxLines: 12,
                        minLines: 8,
                        decoration: const InputDecoration(
                          labelText: 'Content *',
                          helperText:
                              'Markdown is supported: # headings, **bold**, - lists, ``` code blocks, > quotes',
                          helperMaxLines: 2,
                          alignLabelWithHint: true,
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 12),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        value: _isPublished,
                        onChanged: _saving
                            ? null
                            : (value) => setState(() => _isPublished = value),
                        title: const Text(
                          'Published',
                          style: TextStyle(fontWeight: FontWeight.w600),
                        ),
                        subtitle: Text(
                          _isPublished
                              ? 'Visible to everyone on the Articles page'
                              : 'Saved as a draft — only you (and admins) can see it',
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.textMuted,
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'Attachments',
                        style: Theme.of(context).textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'PDF, Office, text/code, images (no SVG), audio/video, ZIP/RAR/7Z — up to 50 MB each.',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: AppColors.textMuted,
                        ),
                      ),
                      const SizedBox(height: 10),
                      if (_existingAttachments.isEmpty && _pending.isEmpty)
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: AppColors.surfaceMuted,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: AppColors.border),
                          ),
                          child: const Text(
                            'No attachments yet.',
                            style: TextStyle(color: AppColors.textSecondary),
                          ),
                        ),
                      ..._existingAttachments.asMap().entries.map((entry) {
                        final index = entry.key;
                        final attachment = entry.value;
                        final details = [
                          if (attachment.extension.isNotEmpty)
                            attachment.extension.toUpperCase(),
                          if (attachment.formattedSize.isNotEmpty)
                            attachment.formattedSize,
                        ].join(' • ');
                        return Container(
                          margin: const EdgeInsets.only(bottom: 8),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: AppColors.border),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                _iconFor(attachment),
                                size: 20,
                                color: AppColors.primary,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      attachment.name,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w600,
                                        fontSize: 13,
                                      ),
                                    ),
                                    if (details.isNotEmpty)
                                      Text(
                                        details,
                                        style: const TextStyle(
                                          fontSize: 11,
                                          color: AppColors.textMuted,
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                              IconButton(
                                tooltip: 'Remove attachment',
                                onPressed: _saving
                                    ? null
                                    : () => setState(
                                        () => _existingAttachments.removeAt(
                                          index,
                                        ),
                                      ),
                                icon: const Icon(
                                  Icons.close_rounded,
                                  size: 18,
                                  color: AppColors.danger,
                                ),
                              ),
                            ],
                          ),
                        );
                      }),
                      ..._pending.asMap().entries.map((entry) {
                        final index = entry.key;
                        final pending = entry.value;
                        return Container(
                          margin: const EdgeInsets.only(bottom: 8),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.primary.withValues(alpha: 0.04),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: AppColors.primary.withValues(alpha: 0.25),
                            ),
                          ),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.cloud_upload_outlined,
                                size: 20,
                                color: AppColors.primary,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      pending.name,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w600,
                                        fontSize: 13,
                                      ),
                                    ),
                                    Text(
                                      '${pending.formattedSize} • uploads when you save',
                                      style: const TextStyle(
                                        fontSize: 11,
                                        color: AppColors.textMuted,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              IconButton(
                                tooltip: 'Remove file',
                                onPressed: _saving
                                    ? null
                                    : () => setState(
                                        () => _pending.removeAt(index),
                                      ),
                                icon: const Icon(
                                  Icons.close_rounded,
                                  size: 18,
                                  color: AppColors.danger,
                                ),
                              ),
                            ],
                          ),
                        );
                      }),
                      const SizedBox(height: 4),
                      OutlinedButton.icon(
                        onPressed: _saving ? null : _pickFiles,
                        icon: const Icon(Icons.attach_file_rounded, size: 18),
                        label: const Text('Add files'),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: _saving
                        ? null
                        : () => Navigator.of(context).pop(false),
                    child: const Text('Cancel'),
                  ),
                  const SizedBox(width: 8),
                  FilledButton.icon(
                    onPressed: _saving ? null : _save,
                    icon: _saving
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(Icons.save_rounded, size: 18),
                    label: Text(_saving ? 'Saving...' : 'Save Changes'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ============================================================================
// EDIT COMMENT DIALOG
// ============================================================================

class _CommentEditDialog extends StatefulWidget {
  const _CommentEditDialog({required this.comment, required this.service});

  final Comment comment;
  final CommunityService service;

  @override
  State<_CommentEditDialog> createState() => _CommentEditDialogState();
}

class _CommentEditDialogState extends State<_CommentEditDialog> {
  late final TextEditingController _controller;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.comment.content);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving) return;
    final content = _controller.text.trim();
    if (content.isEmpty) {
      setState(() => _error = 'Comment cannot be empty.');
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    final ok = await widget.service.updateComment(widget.comment.id, content);
    if (!mounted) return;
    if (ok) {
      Navigator.of(context).pop(true);
    } else {
      setState(() {
        _saving = false;
        _error = widget.service.errorMessage ?? 'Failed to edit comment.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Edit Comment'),
      content: SizedBox(
        width: 480,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (_error != null) ...[
              Text(
                _error!,
                style: const TextStyle(
                  color: AppColors.danger,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 10),
            ],
            TextField(
              controller: _controller,
              enabled: !_saving,
              maxLines: 4,
              minLines: 2,
              autofocus: true,
              decoration: const InputDecoration(
                hintText: 'Edit your comment...',
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _saving ? null : () => Navigator.of(context).pop(false),
          child: const Text('Cancel'),
        ),
        FilledButton.icon(
          onPressed: _saving ? null : _save,
          icon: _saving
              ? const SizedBox(
                  width: 14,
                  height: 14,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
              : const Icon(Icons.check_rounded, size: 18),
          label: Text(_saving ? 'Saving...' : 'Save'),
        ),
      ],
    );
  }
}

// ============================================================================
// REPORT ARTICLE DIALOG
// ============================================================================

class _ReportArticleDialog extends StatefulWidget {
  const _ReportArticleDialog({required this.articleId, required this.service});

  final String articleId;
  final CommunityService service;

  @override
  State<_ReportArticleDialog> createState() => _ReportArticleDialogState();
}

class _ReportArticleDialogState extends State<_ReportArticleDialog> {
  final _controller = TextEditingController();
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_saving) return;
    final reason = _controller.text.trim();
    if (reason.length < 5) {
      setState(
        () => _error = 'Please describe the issue (at least 5 characters).',
      );
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    final ok = await widget.service.createReport(
      articleId: widget.articleId,
      reason: reason,
    );
    if (!mounted) return;
    if (ok) {
      Navigator.of(context).pop(true);
    } else {
      setState(() {
        _saving = false;
        _error = widget.service.errorMessage ?? 'Failed to submit report.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Report Article'),
      content: SizedBox(
        width: 480,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Why are you reporting this article?',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            if (_error != null) ...[
              const SizedBox(height: 10),
              Text(
                _error!,
                style: const TextStyle(
                  color: AppColors.danger,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
            const SizedBox(height: 16),
            TextField(
              controller: _controller,
              enabled: !_saving,
              maxLines: 4,
              decoration: const InputDecoration(
                hintText: 'Describe the issue...',
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _saving ? null : () => Navigator.of(context).pop(false),
          child: const Text('Cancel'),
        ),
        FilledButton.icon(
          style: FilledButton.styleFrom(backgroundColor: AppColors.danger),
          onPressed: _saving ? null : _submit,
          icon: _saving
              ? const SizedBox(
                  width: 14,
                  height: 14,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
              : const Icon(Icons.flag_outlined, size: 18),
          label: Text(_saving ? 'Submitting...' : 'Submit Report'),
        ),
      ],
    );
  }
}

// ============================================================================
// SMALL UI WIDGETS
// ============================================================================

class _ShareTarget {
  final IconData icon;
  final String label;
  final Color color;
  final Uri uri;

  const _ShareTarget({
    required this.icon,
    required this.label,
    required this.color,
    required this.uri,
  });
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
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
            color: c,
            fontWeight: FontWeight.w500,
          ),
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
            style: const TextStyle(color: AppColors.textMuted, fontSize: 13),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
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
            width: double.infinity,
            decoration: BoxDecoration(
              color: AppColors.primaryDark,
              borderRadius: BorderRadius.circular(12),
            ),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Text(
                trimmed.replaceAll('```', ''),
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: Colors.white,
                  fontFamily: 'monospace',
                ),
              ),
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
                    style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                      color: AppColors.textSecondary,
                      height: 1.7,
                    ),
                  ),
                ),
              ],
            ),
          );
        }

        // Numbered lists
        if (RegExp(r'^\d+\.\s').hasMatch(trimmed)) {
          final match = RegExp(
            r'^(\d+)\.\s(.*)',
            dotAll: true,
          ).firstMatch(trimmed);
          if (match != null) {
            return Padding(
              padding: const EdgeInsets.only(left: 16, bottom: 8),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${match.group(1)}. ',
                    style: const TextStyle(
                      fontSize: 16,
                      color: AppColors.textSecondary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Expanded(
                    child: Text(
                      match.group(2)!,
                      style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                        color: AppColors.textSecondary,
                        height: 1.7,
                      ),
                    ),
                  ),
                ],
              ),
            );
          }
        }

        // Blockquote
        if (trimmed.startsWith('> ')) {
          return Container(
            margin: const EdgeInsets.symmetric(vertical: 8),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: AppColors.surfaceMuted,
              borderRadius: BorderRadius.circular(8),
              border: const Border(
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
            style: Theme.of(context).textTheme.bodyLarge?.copyWith(
              color: AppColors.textSecondary,
              height: 1.7,
            ),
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
