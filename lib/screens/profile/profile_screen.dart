import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';

import '../../../models/community.dart';
import '../../../models/user_profile.dart';
import '../../../services/auth_service.dart';
import '../../../services/community_service.dart';
import '../../../theme.dart';
import '../../../widgets/site_scaffold.dart';
import '../../../widgets/responsive.dart';

class ProfileScreen extends StatefulWidget {
  final String? userId;

  const ProfileScreen({super.key, this.userId});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  UserProfile? _profile;
  List<Post> _userPosts = [];
  List<Article> _userArticles = [];
  List<Bookmark> _bookmarks = [];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadProfile();
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadProfile() async {
    final authService = context.read<AuthService>();
    final targetUserId = widget.userId ?? authService.currentUser?.id;

    if (targetUserId == null) {
      if (mounted) Navigator.of(context).pushNamed('/login');
      return;
    }

    try {
      _profile = await authService.getUserProfile(targetUserId);

      // Load user's content
      if (targetUserId == authService.currentUser?.id) {
        final communityService = context.read<CommunityService>();
        await communityService.loadUserPosts(targetUserId);
        await communityService.loadUserArticles(targetUserId);
        _bookmarks = await communityService.loadUserBookmarks();
        _userPosts = communityService.posts;
        _userArticles = communityService.articles;
      }

      if (mounted) setState(() {});
    } catch (e) {
      debugPrint('Error loading profile: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<AuthService>(
      builder: (context, authService, _) {
        if (_profile == null) {
          return SiteScaffold(
            currentPath: widget.userId != null
                ? '/profile/${widget.userId}'
                : '/profile',
            sections: [
              const Section(
                top: 100,
                bottom: 100,
                child: Center(child: CircularProgressIndicator()),
              ),
            ],
          );
        }

        final isOwnProfile =
            widget.userId == null ||
            widget.userId == authService.currentUser?.id;

        return SiteScaffold(
          currentPath: widget.userId != null
              ? '/profile/${widget.userId}'
              : '/profile',
          sections: [
            Section(
              top: 40,
              bottom: 80,
              child: ContentWidth(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Profile Header
                    _buildProfileHeader(
                      context,
                      _profile!,
                      authService,
                      isOwnProfile,
                    ),
                    const SizedBox(height: 32),

                    // Tabs
                    _buildTabs(context, isOwnProfile),
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildProfileHeader(
    BuildContext context,
    UserProfile profile,
    AuthService authService,
    bool isOwnProfile,
  ) {
    return Container(
      padding: const EdgeInsets.all(32),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.border),
        boxShadow: AppTheme.cardShadow,
      ),
      child: Column(
        children: [
          // Avatar and Name
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Stack(
                children: [
                  CircleAvatar(
                    radius: 60,
                    backgroundColor: AppColors.primary.withValues(alpha: 0.1),
                    backgroundImage: profile.avatarUrl != null
                        ? NetworkImage(profile.avatarUrl!)
                        : null,
                    child: profile.avatarUrl == null
                        ? Text(
                            profile.initials,
                            style: TextStyle(
                              color: AppColors.primary,
                              fontWeight: FontWeight.w700,
                              fontSize: 36,
                            ),
                          )
                        : null,
                  ),
                  if (isOwnProfile)
                    Positioned(
                      bottom: 0,
                      right: 0,
                      child: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: AppColors.primary,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: Colors.white, width: 3),
                        ),
                        child: Icon(
                          Icons.edit_rounded,
                          color: Colors.white,
                          size: 20,
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(width: 24),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            profile.displayName,
                            style: Theme.of(context).textTheme.displaySmall
                                ?.copyWith(
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.textPrimary,
                                ),
                          ),
                        ),
                        _RoleBadge(role: profile.role),
                      ],
                    ),
                    const SizedBox(height: 8),
                    if (profile.username != null)
                      Text(
                        '@${profile.username}',
                        style: Theme.of(context).textTheme.bodyLarge
                            ?.copyWith(color: AppColors.textMuted),
                      ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Icon(
                          Icons.calendar_today_rounded,
                          size: 16,
                          color: AppColors.textMuted,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          'Joined ${DateFormat('MMM yyyy').format(profile.createdAt)}',
                          style: Theme.of(context).textTheme.bodyMedium
                              ?.copyWith(color: AppColors.textMuted),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),

          // Bio
          if (profile.bio != null && profile.bio!.isNotEmpty) ...[
            const SizedBox(height: 24),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: AppColors.surfaceMuted,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.border),
              ),
              child: Text(
                profile.bio!,
                style: Theme.of(context).textTheme.bodyLarge
                    ?.copyWith(color: AppColors.textSecondary, height: 1.6),
              ),
            ),
          ],

          // Stats
          const SizedBox(height: 24),
          _buildStatsRow(context, isOwnProfile),

          // Academic info (for students)
          if (profile.isStudent && profile.academicYear != null) ...[
            const SizedBox(height: 24),
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.05),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: AppColors.primary.withValues(alpha: 0.2),
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.school_rounded,
                    color: AppColors.primary,
                    size: 28,
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Academic Year ${profile.academicYear}',
                          style: Theme.of(context).textTheme.titleMedium
                              ?.copyWith(
                                fontWeight: FontWeight.w700,
                                color: AppColors.textPrimary,
                              ),
                        ),
                        if (profile.professionalStatus != null)
                          Text(
                            profile.professionalStatus!,
                            style: Theme.of(context).textTheme.bodyMedium
                                ?.copyWith(color: AppColors.textSecondary),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],

          // Professional status (for engineers)
          if (profile.isEngineer && profile.professionalStatus != null) ...[
            const SizedBox(height: 24),
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.green.withValues(alpha: 0.05),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.green.withValues(alpha: 0.2)),
              ),
              child: Row(
                children: [
                  Icon(Icons.work_rounded, color: Colors.green[700], size: 28),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Professional',
                          style: Theme.of(context).textTheme.titleMedium
                              ?.copyWith(
                                fontWeight: FontWeight.w700,
                                color: AppColors.textPrimary,
                              ),
                        ),
                        Text(
                          profile.professionalStatus!,
                          style: Theme.of(context).textTheme.bodyMedium
                              ?.copyWith(color: AppColors.textSecondary),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],

          // Edit button for own profile
          if (isOwnProfile) ...[
            const SizedBox(height: 24),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    icon: const Icon(Icons.edit_rounded),
                    label: const Text('Edit Profile'),
                    onPressed: () =>
                        Navigator.of(context).pushNamed('/edit-profile'),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildStatsRow(BuildContext context, bool isOwnProfile) {
    final stats = [
      _StatItem(
        label: 'Posts',
        value: _userPosts.length.toString(),
        icon: Icons.article_outlined,
      ),
      _StatItem(
        label: 'Articles',
        value: _userArticles.length.toString(),
        icon: Icons.description_outlined,
      ),
      _StatItem(
        label: 'Bookmarks',
        value: _bookmarks.length.toString(),
        icon: Icons.bookmark_outline_rounded,
      ),
      _StatItem(
        label: 'Reputation',
        value: _calculateReputation(),
        icon: Icons.star_outline_rounded,
      ),
    ];

    return Row(children: stats.map((stat) => Expanded(child: stat)).toList());
  }

  String _calculateReputation() {
    int rep =
        _userPosts.length * 5 + _userArticles.length * 10 + _bookmarks.length;
    if (rep >= 1000) return '${(rep / 1000).toStringAsFixed(1)}K';
    return rep.toString();
  }

  Widget _buildTabs(BuildContext context, bool isOwnProfile) {
    return Column(
      children: [
        // Tab bar
        Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.border),
            boxShadow: AppTheme.cardShadow,
          ),
          child: TabBar(
            controller: _tabController,
            indicator: BoxDecoration(
              border: Border(
                bottom: BorderSide(color: AppColors.primary, width: 3),
              ),
            ),
            indicatorSize: TabBarIndicatorSize.tab,
            labelColor: AppColors.primary,
            unselectedLabelColor: AppColors.textMuted,
            labelStyle: const TextStyle(
              fontWeight: FontWeight.w700,
              fontSize: 14,
            ),
            unselectedLabelStyle: const TextStyle(
              fontWeight: FontWeight.w500,
              fontSize: 14,
            ),
            tabs: [
              const Tab(text: 'Posts'),
              const Tab(text: 'Articles'),
              const Tab(text: 'Bookmarks'),
              if (isOwnProfile) const Tab(text: 'Activity'),
            ],
          ),
        ),

        // Tab content
        Container(
          constraints: const BoxConstraints(minHeight: 400),
          child: TabBarView(
            controller: _tabController,
            children: [
              _buildPostsTab(context),
              _buildArticlesTab(context),
              _buildBookmarksTab(context),
              if (isOwnProfile) _buildActivityTab(context),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildPostsTab(BuildContext context) {
    if (_userPosts.isEmpty) {
      return _buildEmptyTab(
        context,
        icon: Icons.article_outlined,
        title: 'No posts yet',
        subtitle: 'Your posts will appear here',
      );
    }

    return ListView.separated(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.only(top: 16),
      itemCount: _userPosts.length,
      separatorBuilder: (_, _) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        final post = _userPosts[index];
        return _ProfileContentCard(
          title: post.title,
          subtitle: post.category.displayName,
          date: post.createdAt,
          onTap: () => Navigator.of(context).pushNamed('/post/${post.id}'),
          stats: [
            _MiniStat(
              icon: Icons.thumb_up_outlined,
              value: '${post.likeCount ?? 0}',
            ),
            _MiniStat(
              icon: Icons.chat_bubble_outline_rounded,
              value: '${post.commentCount ?? 0}',
            ),
            _MiniStat(
              icon: Icons.visibility_outlined,
              value: '${post.viewCount}',
            ),
          ],
        );
      },
    );
  }

  Widget _buildArticlesTab(BuildContext context) {
    if (_userArticles.isEmpty) {
      return _buildEmptyTab(
        context,
        icon: Icons.description_outlined,
        title: 'No articles yet',
        subtitle: 'Your published articles will appear here',
      );
    }

    return ListView.separated(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.only(top: 16),
      itemCount: _userArticles.length,
      separatorBuilder: (_, _) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        final article = _userArticles[index];
        return _ProfileContentCard(
          title: article.title,
          subtitle: article.category.displayName,
          date: article.publishedAt ?? article.createdAt,
          isDraft: !article.isPublished,
          onTap: () =>
              Navigator.of(context).pushNamed('/article/${article.slug}'),
          stats: [
            _MiniStat(
              icon: Icons.thumb_up_outlined,
              value: '${article.likeCount ?? 0}',
            ),
            _MiniStat(
              icon: Icons.chat_bubble_outline_rounded,
              value: '${article.commentCount ?? 0}',
            ),
            _MiniStat(
              icon: Icons.visibility_outlined,
              value: '${article.viewCount}',
            ),
            if (article.averageRating != null)
              _MiniStat(
                icon: Icons.star_outlined,
                value: article.averageRating!.toStringAsFixed(1),
                color: Colors.amber[700]!,
              ),
          ],
        );
      },
    );
  }

  Widget _buildBookmarksTab(BuildContext context) {
    if (_bookmarks.isEmpty) {
      return _buildEmptyTab(
        context,
        icon: Icons.bookmark_outline_rounded,
        title: 'No bookmarks yet',
        subtitle: 'Save posts, articles, and resources to find them here',
      );
    }

    return ListView.separated(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.only(top: 16),
      itemCount: _bookmarks.length,
      separatorBuilder: (_, _) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        final bookmark = _bookmarks[index];
        return Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.border),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  bookmark.postId != null
                      ? Icons.article_outlined
                      : bookmark.articleId != null
                      ? Icons.description_outlined
                      : Icons.insert_drive_file_outlined,
                  color: AppColors.primary,
                  size: 20,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      bookmark.postId != null
                          ? 'Post'
                          : bookmark.articleId != null
                          ? 'Article'
                          : 'Resource',
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: AppColors.primary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      'Bookmarked ${_formatDate(bookmark.createdAt)}',
                      style: Theme.of(context).textTheme.bodySmall
                          ?.copyWith(color: AppColors.textMuted),
                    ),
                  ],
                ),
              ),
              TextButton(
                onPressed: () {
                  // Navigate to bookmarked content
                },
                child: const Text('View'),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildActivityTab(BuildContext context) {
    return _buildEmptyTab(
      context,
      icon: Icons.history_rounded,
      title: 'Activity Feed',
      subtitle: 'Your recent activity will appear here',
    );
  }

  Widget _buildEmptyTab(
    BuildContext context, {
    required IconData icon,
    required String title,
    required String subtitle,
  }) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(64),
        child: Column(
          children: [
            Icon(icon, size: 64, color: AppColors.textMuted),
            const SizedBox(height: 16),
            Text(
              title,
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                color: AppColors.textSecondary,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              subtitle,
              style: Theme.of(context).textTheme.bodyLarge
                  ?.copyWith(color: AppColors.textMuted),
              textAlign: TextAlign.center,
            ),
          ],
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
}

class _RoleBadge extends StatelessWidget {
  final UserRole role;

  const _RoleBadge({required this.role});

  @override
  Widget build(BuildContext context) {
    Color color;
    IconData icon;
    String label;

    switch (role) {
      case UserRole.admin:
        color = Colors.red;
        icon = Icons.shield_rounded;
        label = 'Admin';
        break;
      case UserRole.engineer:
        color = Colors.green;
        icon = Icons.engineering_rounded;
        label = 'Engineer';
        break;
      case UserRole.student:
        color = AppColors.primary;
        icon = Icons.school_rounded;
        label = 'Student';
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.w700,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }
}

class _StatItem extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;

  const _StatItem({
    required this.label,
    required this.value,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Icon(icon, size: 24, color: AppColors.primary),
        const SizedBox(height: 8),
        Text(
          value,
          style: Theme.of(context).textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.w800,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: Theme.of(context).textTheme.bodySmall
              ?.copyWith(color: AppColors.textMuted),
        ),
      ],
    );
  }
}

class _ProfileContentCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final DateTime date;
  final bool isDraft;
  final VoidCallback onTap;
  final List<_MiniStat> stats;

  const _ProfileContentCard({
    required this.title,
    required this.subtitle,
    required this.date,
    this.isDraft = false,
    required this.onTap,
    required this.stats,
  });

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.border),
            boxShadow: AppTheme.cardShadow,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: isDraft
                          ? Colors.orange.withValues(alpha: 0.1)
                          : AppColors.primary.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      isDraft ? 'Draft' : 'Published',
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: isDraft ? Colors.orange[700] : AppColors.primary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const Spacer(),
                  Text(
                    _formatDate(date),
                    style: Theme.of(context).textTheme.bodySmall
                        ?.copyWith(color: AppColors.textMuted),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                title,
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 4),
              Text(
                subtitle,
                style: Theme.of(context).textTheme.bodySmall
                    ?.copyWith(color: AppColors.textMuted),
              ),
              const SizedBox(height: 12),
              Wrap(spacing: 16, runSpacing: 8, children: stats),
            ],
          ),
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
}

class _MiniStat extends StatelessWidget {
  final IconData icon;
  final String value;
  final Color? color;

  const _MiniStat({required this.icon, required this.value, this.color});

  @override
  Widget build(BuildContext context) {
    final c = color ?? AppColors.textMuted;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: c),
        const SizedBox(width: 4),
        Text(
          value,
          style: Theme.of(context).textTheme.labelSmall
              ?.copyWith(color: c, fontWeight: FontWeight.w500),
        ),
      ],
    );
  }
}
