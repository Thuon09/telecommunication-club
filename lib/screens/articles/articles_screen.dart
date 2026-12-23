import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../models/community.dart';
import '../../../services/community_service.dart';
import '../../../services/auth_service.dart';
import '../../../theme.dart';
import '../../../widgets/site_scaffold.dart';
import '../../../widgets/responsive.dart';
import '../../../widgets/buttons.dart';

class ArticlesScreen extends StatefulWidget {
  const ArticlesScreen({super.key});

  @override
  State<ArticlesScreen> createState() => _ArticlesScreenState();
}

class _ArticlesScreenState extends State<ArticlesScreen> {
  PostCategory? _selectedCategory;
  String _searchQuery = '';
  final _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadArticles();
    });
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 200) {
      context.read<CommunityService>().loadArticles(
        limit: 20,
        offset: _scrollController.position.pixels ~/ 500, // rough pagination
      );
    }
  }

  Future<void> _loadArticles() async {
    final communityService = context.read<CommunityService>();
    await communityService.loadArticles(
      category: _selectedCategory,
      searchQuery: _searchQuery,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Consumer2<CommunityService, AuthService>(
      builder: (context, communityService, authService, _) {
        return SiteScaffold(
          currentPath: '/articles',
          sections: [
            Section(
              top: 60,
              bottom: 80,
              child: ContentWidth(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Header
                    _buildHeader(context, authService),
                    const SizedBox(height: 32),

                    // Search & Filters
                    _buildSearchAndFilters(context),
                    const SizedBox(height: 24),

                    // Articles grid
                    _buildArticlesGrid(context, communityService, authService),
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildHeader(BuildContext context, AuthService authService) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Technical Articles',
          style: Theme.of(context).textTheme.displayMedium?.copyWith(
            fontWeight: FontWeight.w800,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'In-depth technical articles, tutorials, and research papers from the telecom community',
          style: Theme.of(context).textTheme.bodyLarge
              ?.copyWith(color: AppColors.textSecondary),
        ),
        const SizedBox(height: 24),
        if (authService.isAuthenticated)
          GradientButton(
            label: 'Write Article',
            icon: Icons.edit_rounded,
            onPressed: () => Navigator.of(context).pushNamed('/create-article'),
          ),
      ],
    );
  }

  Widget _buildSearchAndFilters(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isMobile = constraints.maxWidth < 768;

        if (isMobile) {
          return Column(
            children: [
              _buildSearchField(context),
              const SizedBox(height: 16),
              _buildCategoryFilter(context),
            ],
          );
        }

        return Row(
          children: [
            Expanded(flex: 3, child: _buildSearchField(context)),
            const SizedBox(width: 24),
            Expanded(child: _buildCategoryFilter(context)),
          ],
        );
      },
    );
  }

  Widget _buildSearchField(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
        boxShadow: AppTheme.cardShadow,
      ),
      child: TextField(
        decoration: InputDecoration(
          hintText: 'Search articles...',
          prefixIcon: Icon(Icons.search_rounded, color: AppColors.textMuted),
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(vertical: 16),
        ),
        onChanged: (value) {
          _searchQuery = value;
          _loadArticles();
        },
        onSubmitted: (_) => _loadArticles(),
      ),
    );
  }

  Widget _buildCategoryFilter(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
        boxShadow: AppTheme.cardShadow,
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<PostCategory?>(
          value: _selectedCategory,
          hint: Text(
            'All Categories',
            style: Theme.of(context).textTheme.bodyMedium
                ?.copyWith(color: AppColors.textSecondary),
          ),
          isExpanded: true,
          icon: Icon(
            Icons.keyboard_arrow_down_rounded,
            color: AppColors.textMuted,
          ),
          items: [
            const DropdownMenuItem<PostCategory?>(
              value: null,
              child: Text('All Categories'),
            ),
            ...PostCategory.values.map(
              (cat) => DropdownMenuItem<PostCategory?>(
                value: cat,
                child: Row(
                  children: [
                    Icon(cat.icon, size: 18, color: AppColors.primary),
                    const SizedBox(width: 8),
                    Text(cat.displayName),
                  ],
                ),
              ),
            ),
          ],
          onChanged: (value) {
            setState(() => _selectedCategory = value);
            _loadArticles();
          },
        ),
      ),
    );
  }

  Widget _buildArticlesGrid(
    BuildContext context,
    CommunityService communityService,
    AuthService authService,
  ) {
    if (communityService.isLoadingArticles &&
        communityService.articles.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(64),
          child: CircularProgressIndicator(),
        ),
      );
    }

    if (communityService.articles.isEmpty) {
      return _buildEmptyState(context, authService);
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final isMobile = constraints.maxWidth < 768;
        final isTablet = constraints.maxWidth < 1200;

        if (isMobile) {
          return ListView.separated(
            controller: _scrollController,
            shrinkWrap: true,
            physics: const ClampingScrollPhysics(),
            itemCount:
                communityService.articles.length +
                (communityService.isLoadingArticles ? 1 : 0),
            separatorBuilder: (_, _) => const SizedBox(height: 16),
            itemBuilder: (context, index) {
              if (index >= communityService.articles.length) {
                return const Padding(
                  padding: EdgeInsets.all(24),
                  child: Center(child: CircularProgressIndicator()),
                );
              }
              return _ArticleCard(
                article: communityService.articles[index],
                onTap: () => Navigator.of(context).pushNamed(
                  '/article/${communityService.articles[index].slug}',
                ),
              );
            },
          );
        }

        final crossAxisCount = isTablet ? 2 : 3;

        return GridView.builder(
          controller: _scrollController,
          shrinkWrap: true,
          physics: const ClampingScrollPhysics(),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: crossAxisCount,
            childAspectRatio: 0.85,
            crossAxisSpacing: 20,
            mainAxisSpacing: 20,
          ),
          itemCount:
              communityService.articles.length +
              (communityService.isLoadingArticles ? 1 : 0),
          itemBuilder: (context, index) {
            if (index >= communityService.articles.length) {
              return const Center(child: CircularProgressIndicator());
            }
            return _ArticleCard(
              article: communityService.articles[index],
              onTap: () => Navigator.of(
                context,
              ).pushNamed('/article/${communityService.articles[index].slug}'),
            );
          },
        );
      },
    );
  }

  Widget _buildEmptyState(BuildContext context, AuthService authService) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(64),
        child: Column(
          children: [
            Icon(Icons.article_outlined, size: 80, color: AppColors.textMuted),
            const SizedBox(height: 24),
            Text(
              'No articles found',
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                color: AppColors.textSecondary,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'Be the first to share your knowledge with the community',
              style: Theme.of(context).textTheme.bodyLarge
                  ?.copyWith(color: AppColors.textMuted),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            if (authService.isAuthenticated)
              GradientButton(
                label: 'Write Your First Article',
                icon: Icons.edit_rounded,
                onPressed: () =>
                    Navigator.of(context).pushNamed('/create-article'),
              ),
          ],
        ),
      ),
    );
  }
}

class _ArticleCard extends StatelessWidget {
  final Article article;
  final VoidCallback onTap;

  const _ArticleCard({required this.article, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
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
                    top: Radius.circular(16),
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
                          size: 48,
                          color: AppColors.primary.withValues(alpha: 0.5),
                        ),
                      ),
                    ),
                  ),
                )
              else
                Container(
                  height: 160,
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.1),
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(16),
                    ),
                  ),
                  child: Center(
                    child: Icon(
                      article.category.icon,
                      size: 48,
                      color: AppColors.primary.withValues(alpha: 0.5),
                    ),
                  ),
                ),

              // Content
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Category badge
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.primary.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              article.category.icon,
                              size: 12,
                              color: AppColors.primary,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              article.category.displayName,
                              style: Theme.of(context).textTheme.labelSmall
                                  ?.copyWith(
                                    color: AppColors.primary,
                                    fontWeight: FontWeight.w700,
                                  ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),

                      // Title
                      Text(
                        article.title,
                        style: Theme.of(context).textTheme.titleMedium
                            ?.copyWith(
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary,
                            ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 8),

                      // Author & Meta
                      Row(
                        children: [
                          CircleAvatar(
                            radius: 12,
                            backgroundColor: AppColors.primary.withValues(
                              alpha: 0.1,
                            ),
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
                                      fontSize: 10,
                                    ),
                                  )
                                : null,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              article.authorName ?? 'Unknown',
                              style: Theme.of(context).textTheme.labelSmall
                                  ?.copyWith(
                                    color: AppColors.textSecondary,
                                    fontWeight: FontWeight.w600,
                                  ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),

                      // Stats row
                      Row(
                        children: [
                          if (article.readingTimeMinutes != null) ...[
                            Icon(
                              Icons.access_time_rounded,
                              size: 12,
                              color: AppColors.textMuted,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              '${article.readingTimeMinutes} min read',
                              style: Theme.of(context).textTheme.labelSmall
                                  ?.copyWith(color: AppColors.textMuted),
                            ),
                            const SizedBox(width: 16),
                          ],
                          Icon(
                            Icons.visibility_rounded,
                            size: 12,
                            color: AppColors.textMuted,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            _formatCount(article.viewCount),
                            style: Theme.of(context).textTheme.labelSmall
                                ?.copyWith(color: AppColors.textMuted),
                          ),
                          const SizedBox(width: 16),
                          Icon(
                            Icons.thumb_up_outlined,
                            size: 12,
                            color: AppColors.textMuted,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            _formatCount(article.likeCount ?? 0),
                            style: Theme.of(context).textTheme.labelSmall
                                ?.copyWith(color: AppColors.textMuted),
                          ),
                        ],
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
  }

  String _formatCount(int count) {
    if (count >= 1000000) {
      return '${(count / 1000000).toStringAsFixed(1)}M';
    } else if (count >= 1000) {
      return '${(count / 1000).toStringAsFixed(1)}K';
    }
    return count.toString();
  }
}
