import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../config/supabase_config.dart';
import '../../../models/academic.dart';
import '../../../models/community.dart';
import '../../../models/resource.dart';
import '../../../models/user_profile.dart';
import '../../../services/academic_service.dart';
import '../../../services/auth_service.dart';
import '../../../services/community_service.dart';
import '../../../services/supabase_service.dart';
import '../../../theme.dart';
import '../../../utils/navigation.dart';
import '../../../widgets/buttons.dart';
import '../../../widgets/curriculum_editor_dialogs.dart';
import '../../../widgets/responsive.dart';
import '../../../widgets/site_scaffold.dart';

class AdminDashboardScreen extends StatefulWidget {
  const AdminDashboardScreen({super.key});

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  // Stats
  Map<String, int> _stats = {};
  bool _statsLoading = true;
  String? _statsError;

  // Users
  List<Map<String, dynamic>> _users = [];
  bool _usersLoading = true;
  String? _usersError;
  final Set<String> _busyUsers = {};

  // Content
  List<Post> _posts = [];
  List<Article> _articles = [];
  List<Map<String, dynamic>> _comments = [];
  bool _contentLoading = true;
  String? _contentError;
  int _contentSegment = 0;
  final Set<String> _busyContent = {};

  // Reports
  List<Map<String, dynamic>> _reports = [];
  bool _reportsLoading = true;
  String? _reportsError;
  final Set<String> _busyReports = {};

  // Resources
  List<Map<String, dynamic>> _pendingResources = [];
  bool _resourcesLoading = true;
  String? _resourcesError;
  final Set<String> _busyResources = {};

  // Academic
  bool _curriculumLoading = true;
  String? _curriculumError;
  bool _academicBusy = false;
  bool _initialExpansionDone = false;
  final Set<String> _expandedYears = {};
  final Set<String> _expandedSemesters = {};
  final Set<String> _expandedSubjects = {};
  final Set<String> _expandedChapters = {};

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 5, vsync: this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadAll();
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadAll() async {
    await Future.wait([
      _loadStats(),
      _loadUsers(),
      _loadContent(),
      _loadCurriculum(initial: true),
      _loadReports(),
      _loadPendingResources(),
    ]);
  }

  // ===== LOADERS =====

  Future<void> _loadStats() async {
    if (mounted) {
      setState(() {
        _statsLoading = true;
        _statsError = null;
      });
    }
    try {
      final db = SupabaseService.instance.db;
      final profiles = await db.from('profiles').select('id');
      final posts = await db.from('posts').select('id');
      final articles = await db.from('articles').select('id');
      final resources = await db.from('resources').select('id');
      final pendingReports = await db
          .from('reports')
          .select('id')
          .eq('status', 'pending');
      final pendingResources = await db
          .from('resources')
          .select('id')
          .eq('is_approved', false)
          .eq('is_active', true);
      final subjects = await db.from('subjects').select('id');
      final lessons = await db.from('lessons').select('id');

      if (!mounted) return;
      setState(() {
        _stats = {
          'users': (profiles as List).length,
          'posts': (posts as List).length,
          'articles': (articles as List).length,
          'resources': (resources as List).length,
          'pending_reports': (pendingReports as List).length,
          'pending_resources': (pendingResources as List).length,
          'subjects': (subjects as List).length,
          'lessons': (lessons as List).length,
        };
        _statsLoading = false;
      });
    } catch (e) {
      debugPrint('Error loading admin stats: $e');
      if (!mounted) return;
      setState(() {
        _statsError = 'Could not load dashboard statistics';
        _statsLoading = false;
      });
    }
  }

  Future<void> _loadUsers() async {
    if (mounted) {
      setState(() {
        _usersLoading = true;
        _usersError = null;
      });
    }
    try {
      final response = await SupabaseService.instance.db.rpc(
        'admin_list_profiles',
      );
      final users =
          List<Map<String, dynamic>>.from(
            response as List,
          ).map((row) => Map<String, dynamic>.from(row)).toList()..sort(
            (a, b) => (b['created_at'] as String? ?? '').compareTo(
              a['created_at'] as String? ?? '',
            ),
          );
      if (!mounted) return;
      setState(() {
        _users = users;
        _usersLoading = false;
      });
    } catch (e) {
      debugPrint('Error loading users: $e');
      if (!mounted) return;
      setState(() {
        _usersError = 'Could not load registered users';
        _usersLoading = false;
      });
    }
  }

  Future<void> _loadContent() async {
    if (mounted) {
      setState(() {
        _contentLoading = true;
        _contentError = null;
      });
    }
    try {
      final db = SupabaseService.instance.db;
      final postsRaw = await db
          .from('posts')
          .select('*, profiles!author_id(username, full_name, avatar_url)')
          .order('created_at', ascending: false)
          .limit(100);
      final articlesRaw = await db
          .from('articles')
          .select('*, profiles!author_id(username, full_name, avatar_url)')
          .order('created_at', ascending: false)
          .limit(100);
      final commentsRaw = await db
          .from('comments')
          .select('*, profiles!author_id(username, full_name, avatar_url)')
          .order('created_at', ascending: false)
          .limit(100);

      if (!mounted) return;
      setState(() {
        _posts = (postsRaw as List)
            .whereType<Map>()
            .map((row) => _postFromRow(Map<String, dynamic>.from(row)))
            .toList();
        _articles = (articlesRaw as List)
            .whereType<Map>()
            .map((row) => _articleFromRow(Map<String, dynamic>.from(row)))
            .toList();
        _comments = (commentsRaw as List)
            .whereType<Map>()
            .map((row) => Map<String, dynamic>.from(row))
            .toList();
        _contentLoading = false;
      });
    } catch (e) {
      debugPrint('Error loading content: $e');
      if (!mounted) return;
      setState(() {
        _contentError = 'Could not load community content';
        _contentLoading = false;
      });
    }
  }

  Future<void> _loadReports() async {
    if (mounted) {
      setState(() {
        _reportsLoading = true;
        _reportsError = null;
      });
    }
    try {
      final response = await SupabaseService.instance.db
          .from('reports')
          .select('''
            *,
            reporter:profiles!reporter_id(username, full_name, avatar_url),
            post:posts(id, title, author_id),
            comment:comments(id, content, author_id),
            article:articles(id, title, slug, author_id)
          ''')
          .eq('status', 'pending')
          .order('created_at', ascending: false)
          .limit(100);
      if (!mounted) return;
      setState(() {
        _reports = (response as List)
            .whereType<Map>()
            .map((row) => Map<String, dynamic>.from(row))
            .toList();
        _reportsLoading = false;
      });
    } catch (e) {
      debugPrint('Error loading reports: $e');
      if (!mounted) return;
      setState(() {
        _reportsError = 'Could not load pending reports';
        _reportsLoading = false;
      });
    }
  }

  Future<void> _loadPendingResources() async {
    if (mounted) {
      setState(() {
        _resourcesLoading = true;
        _resourcesError = null;
      });
    }
    try {
      final response = await SupabaseService.instance.db
          .from('resources')
          .select('''
            *,
            uploader:profiles!uploaded_by(username, full_name, avatar_url),
            subject:subjects!subject_id(title),
            chapter:chapters!chapter_id(title),
            lesson:lessons!lesson_id(title)
          ''')
          .eq('is_approved', false)
          .eq('is_active', true)
          .order('created_at', ascending: false)
          .limit(100);
      if (!mounted) return;
      setState(() {
        _pendingResources = (response as List)
            .whereType<Map>()
            .map((row) => Map<String, dynamic>.from(row))
            .toList();
        _resourcesLoading = false;
      });
    } catch (e) {
      debugPrint('Error loading pending resources: $e');
      if (!mounted) return;
      setState(() {
        _resourcesError = 'Could not load pending resources';
        _resourcesLoading = false;
      });
    }
  }

  Future<void> _loadCurriculum({bool initial = false}) async {
    if (mounted) {
      setState(() {
        _curriculumLoading = true;
        _curriculumError = null;
      });
    }
    await AcademicService.instance.loadAdminTree();
    if (!mounted) return;
    final service = AcademicService.instance;
    setState(() {
      _curriculumLoading = false;
      _curriculumError = service.errorMessage;
      if (initial && !_initialExpansionDone) {
        _expandedYears.addAll(service.adminTree.map((node) => node.year.id));
        _initialExpansionDone = true;
      }
    });
  }

  Post _postFromRow(Map<String, dynamic> row) {
    final post = Post.fromJson(row);
    final profile = row['profiles'];
    if (profile is Map) {
      post.authorName =
          (profile['full_name'] as String?) ?? (profile['username'] as String?);
      post.authorAvatarUrl = profile['avatar_url'] as String?;
    }
    return post;
  }

  Article _articleFromRow(Map<String, dynamic> row) {
    final article = Article.fromJson(row);
    final profile = row['profiles'];
    if (profile is Map) {
      article.authorName =
          (profile['full_name'] as String?) ?? (profile['username'] as String?);
      article.authorAvatarUrl = profile['avatar_url'] as String?;
    }
    return article;
  }

  // ===== HELPERS =====

  void _showSuccess(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(successSnackBar(message));
  }

  void _showError(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(errorSnackBar(message));
  }

  Map<String, dynamic>? _asMap(dynamic value) {
    if (value is Map) return Map<String, dynamic>.from(value);
    return null;
  }

  String _userDisplayName(Map<String, dynamic> user) {
    final fullName = (user['full_name'] as String?)?.trim();
    if (fullName != null && fullName.isNotEmpty) return fullName;
    final username = (user['username'] as String?)?.trim();
    if (username != null && username.isNotEmpty) return username;
    final email = (user['email'] as String?)?.trim();
    if (email != null && email.isNotEmpty) return email;
    return 'Unknown user';
  }

  String _statValue(String key) {
    if (_statsError != null) return '—';
    if (_statsLoading && !_stats.containsKey(key)) return '…';
    return _stats[key]?.toString() ?? '0';
  }

  Widget _buildAvatar({String? url, required String name, double radius = 18}) {
    final trimmed = url?.trim();
    if (trimmed != null && trimmed.isNotEmpty) {
      return CircleAvatar(
        radius: radius,
        backgroundImage: NetworkImage(trimmed),
      );
    }
    final initial = name.trim().isEmpty ? 'U' : name.trim()[0].toUpperCase();
    return CircleAvatar(
      radius: radius,
      backgroundColor: AppColors.primary.withValues(alpha: 0.1),
      child: Text(
        initial,
        style: TextStyle(
          color: AppColors.primary,
          fontWeight: FontWeight.w700,
          fontSize: radius * 0.8,
        ),
      ),
    );
  }

  // ===== PAGE =====

  @override
  Widget build(BuildContext context) {
    return Consumer<AuthService>(
      builder: (context, authService, _) {
        if (!authService.isAdmin) {
          return SiteScaffold(
            currentPath: '/admin',
            sections: [
              Section(
                top: 100,
                bottom: 100,
                child: ContentWidth(
                  child: Center(
                    child: Column(
                      children: [
                        const Icon(
                          Icons.block_rounded,
                          size: 64,
                          color: AppColors.danger,
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'Admin Access Required',
                          style: Theme.of(context).textTheme.headlineSmall
                              ?.copyWith(color: AppColors.textSecondary),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'You do not have permission to access the admin dashboard.',
                          style: Theme.of(context).textTheme.bodyLarge
                              ?.copyWith(color: AppColors.textMuted),
                        ),
                        const SizedBox(height: 24),
                        OutlinedButton(
                          onPressed: () => Navigator.of(context).pop(),
                          child: const Text('Go Back'),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          );
        }

        final pendingReports = _stats['pending_reports'] ?? 0;
        final pendingResources = _stats['pending_resources'] ?? 0;

        return SiteScaffold(
          currentPath: '/admin',
          sections: [
            Section(
              top: 40,
              bottom: 80,
              child: ContentWidth(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 16,
                      runSpacing: 12,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.admin_panel_settings_rounded,
                                  size: 30,
                                  color: Colors.red[600],
                                ),
                                const SizedBox(width: 10),
                                Text(
                                  'Admin Dashboard',
                                  style: Theme.of(context)
                                      .textTheme
                                      .displaySmall
                                      ?.copyWith(
                                        fontWeight: FontWeight.w800,
                                        color: AppColors.textPrimary,
                                      ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'Live platform data and moderation tools',
                              style: Theme.of(context).textTheme.bodyLarge
                                  ?.copyWith(color: AppColors.textSecondary),
                            ),
                          ],
                        ),
                        GradientButton(
                          label: 'Refresh All',
                          icon: Icons.refresh_rounded,
                          height: 46,
                          onPressed: _loadAll,
                        ),
                      ],
                    ),
                    const SizedBox(height: 28),
                    _buildStatsGrid(context),
                    const SizedBox(height: 28),
                    _buildTabs(
                      context,
                      pendingReports: pendingReports,
                      pendingResources: pendingResources,
                    ),
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildStatsGrid(BuildContext context) {
    final pendingReports = _stats['pending_reports'] ?? 0;
    final pendingResources = _stats['pending_resources'] ?? 0;
    final stats = [
      _StatCard(
        title: 'Total Users',
        value: _statValue('users'),
        subtitle: 'Registered profiles',
        icon: Icons.people_rounded,
        color: AppColors.primary,
      ),
      _StatCard(
        title: 'Posts',
        value: _statValue('posts'),
        subtitle: 'Community posts',
        icon: Icons.forum_rounded,
        color: Colors.blue,
      ),
      _StatCard(
        title: 'Articles',
        value: _statValue('articles'),
        subtitle: 'Published & drafts',
        icon: Icons.description_rounded,
        color: Colors.green,
      ),
      _StatCard(
        title: 'Resources',
        value: _statValue('resources'),
        subtitle: 'All uploaded files',
        icon: Icons.insert_drive_file_rounded,
        color: Colors.orange,
      ),
      _StatCard(
        title: 'Subjects',
        value: _statValue('subjects'),
        subtitle: 'Across all semesters',
        icon: Icons.book_rounded,
        color: Colors.purple,
      ),
      _StatCard(
        title: 'Lessons',
        value: _statValue('lessons'),
        subtitle: 'Curriculum lessons',
        icon: Icons.play_circle_outline_rounded,
        color: Colors.teal,
      ),
      _StatCard(
        title: 'Pending Reports',
        value: _statValue('pending_reports'),
        subtitle: pendingReports > 0 ? 'Needs review' : 'All clear',
        icon: Icons.flag_rounded,
        color: Colors.red,
        isAlert: pendingReports > 0,
      ),
      _StatCard(
        title: 'Pending Resources',
        value: _statValue('pending_resources'),
        subtitle: pendingResources > 0 ? 'Needs review' : 'All clear',
        icon: Icons.pending_actions_rounded,
        color: Colors.amber[700]!,
        isAlert: pendingResources > 0,
      ),
    ];

    if (_statsError != null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            margin: const EdgeInsets.only(bottom: 12),
            decoration: BoxDecoration(
              color: AppColors.danger.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: AppColors.danger.withValues(alpha: 0.3),
              ),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.error_outline_rounded,
                  size: 18,
                  color: AppColors.danger,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    _statsError!,
                    style: const TextStyle(
                      color: AppColors.danger,
                      fontWeight: FontWeight.w600,
                      fontSize: 12,
                    ),
                  ),
                ),
                TextButton(onPressed: _loadStats, child: const Text('Retry')),
              ],
            ),
          ),
          _buildStatsGridLayout(stats),
        ],
      );
    }

    return _buildStatsGridLayout(stats);
  }

  Widget _buildStatsGridLayout(List<Widget> stats) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final crossAxisCount = constraints.maxWidth > 1200
            ? 4
            : constraints.maxWidth > 900
            ? 3
            : constraints.maxWidth > 600
            ? 2
            : 1;

        return GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: crossAxisCount,
            mainAxisExtent: 184,
            crossAxisSpacing: 16,
            mainAxisSpacing: 16,
          ),
          itemCount: stats.length,
          itemBuilder: (context, index) => stats[index],
        );
      },
    );
  }

  Widget _buildTabs(
    BuildContext context, {
    required int pendingReports,
    required int pendingResources,
  }) {
    return Column(
      children: [
        Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.border),
            boxShadow: AppTheme.cardShadow,
          ),
          child: TabBar(
            controller: _tabController,
            indicator: const BoxDecoration(
              border: Border(
                bottom: BorderSide(color: AppColors.primary, width: 3),
              ),
            ),
            indicatorSize: TabBarIndicatorSize.tab,
            labelColor: AppColors.primary,
            unselectedLabelColor: AppColors.textMuted,
            labelStyle: const TextStyle(
              fontWeight: FontWeight.w700,
              fontSize: 13,
            ),
            unselectedLabelStyle: const TextStyle(
              fontWeight: FontWeight.w500,
              fontSize: 13,
            ),
            isScrollable: true,
            tabs: [
              const Tab(text: 'Users'),
              const Tab(text: 'Content'),
              const Tab(text: 'Academic'),
              Tab(
                text: pendingReports > 0
                    ? 'Reports ($pendingReports)'
                    : 'Reports',
              ),
              Tab(
                text: pendingResources > 0
                    ? 'Resources ($pendingResources)'
                    : 'Resources',
              ),
            ],
          ),
        ),
        SizedBox(
          height: 600,
          child: TabBarView(
            controller: _tabController,
            children: [
              _buildUsersTab(context),
              _buildContentTab(context),
              _buildAcademicTab(context),
              _buildReportsTab(context),
              _buildResourcesTab(context),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildTabFrame({
    required String title,
    required String subtitle,
    required VoidCallback onRefresh,
    required Widget child,
    bool refreshing = false,
  }) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 12, 6),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              if (refreshing)
                const Padding(
                  padding: EdgeInsets.all(12),
                  child: SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                ),
              IconButton(
                tooltip: 'Refresh',
                onPressed: refreshing ? null : onRefresh,
                icon: const Icon(Icons.refresh_rounded),
              ),
            ],
          ),
        ),
        Expanded(child: child),
      ],
    );
  }

  Widget _buildStateMessage({
    required IconData icon,
    required String title,
    required String subtitle,
    Color? iconColor,
    String? actionLabel,
    VoidCallback? onAction,
  }) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 48, color: iconColor ?? AppColors.textMuted),
            const SizedBox(height: 12),
            Text(
              title,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 4),
            Text(
              subtitle,
              style: const TextStyle(color: AppColors.textSecondary),
              textAlign: TextAlign.center,
            ),
            if (actionLabel != null && onAction != null) ...[
              const SizedBox(height: 16),
              OutlinedButton(onPressed: onAction, child: Text(actionLabel)),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildTabContent({
    required bool loading,
    required String? error,
    required VoidCallback onRetry,
    required bool isEmpty,
    required Widget child,
    required IconData emptyIcon,
    required String emptyTitle,
    required String emptySubtitle,
    String? emptyActionLabel,
    VoidCallback? onEmptyAction,
  }) {
    if (error != null && isEmpty && !loading) {
      return _buildStateMessage(
        icon: Icons.error_outline_rounded,
        iconColor: AppColors.danger,
        title: 'Could not load data',
        subtitle: error,
        actionLabel: 'Try again',
        onAction: onRetry,
      );
    }
    if (loading && isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }
    if (isEmpty) {
      return _buildStateMessage(
        icon: emptyIcon,
        title: emptyTitle,
        subtitle: emptySubtitle,
        actionLabel: emptyActionLabel,
        onAction: onEmptyAction,
      );
    }
    return child;
  }

  // ===== USERS =====

  Widget _buildUsersTab(BuildContext context) {
    return _buildTabFrame(
      title: 'Users',
      subtitle:
          '${_users.length} registered profile${_users.length == 1 ? '' : 's'}',
      refreshing: _usersLoading,
      onRefresh: _loadUsers,
      child: _buildTabContent(
        loading: _usersLoading,
        error: _usersError,
        onRetry: _loadUsers,
        isEmpty: _users.isEmpty,
        emptyIcon: Icons.people_outline_rounded,
        emptyTitle: 'No users found',
        emptySubtitle: 'Registered profiles will appear here.',
        child: LayoutBuilder(
          builder: (context, constraints) {
            final isMobile = constraints.maxWidth < 860;
            if (isMobile) {
              return ListView.separated(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                itemCount: _users.length,
                separatorBuilder: (_, _) => const SizedBox(height: 12),
                itemBuilder: (context, index) =>
                    _buildUserCard(context, _users[index]),
              );
            }
            return ListView(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
              children: [
                _buildUserTableHeader(),
                const SizedBox(height: 8),
                for (final user in _users) ...[
                  _buildUserTableRow(context, user),
                  const SizedBox(height: 6),
                ],
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildUserTableHeader() {
    const style = TextStyle(
      fontWeight: FontWeight.w700,
      fontSize: 12,
      color: AppColors.textSecondary,
    );
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.surfaceMuted,
        borderRadius: BorderRadius.circular(12),
      ),
      child: const Row(
        children: [
          Expanded(flex: 3, child: Text('User', style: style)),
          Expanded(flex: 2, child: Text('Role', style: style)),
          Expanded(flex: 2, child: Text('Joined', style: style)),
          Expanded(flex: 2, child: Text('Details', style: style)),
          Expanded(
            flex: 2,
            child: Text('Actions', style: style, textAlign: TextAlign.end),
          ),
        ],
      ),
    );
  }

  Widget _buildUserTableRow(BuildContext context, Map<String, dynamic> user) {
    final id = user['id'] as String? ?? '';
    final role = UserRole.fromString(user['role'] as String? ?? 'student');
    final busy = _busyUsers.contains(id);
    final isSelf = id == AuthService.instance.currentUser?.id;
    final name = _userDisplayName(user);
    final username = (user['username'] as String?)?.trim() ?? '';
    final email = (user['email'] as String?)?.trim() ?? '';
    final detailParts = <String>[];
    final academicYear = user['academic_year'];
    if (academicYear != null) detailParts.add('Year $academicYear');
    final professional = (user['professional_status'] as String?)?.trim();
    if (professional != null && professional.isNotEmpty) {
      detailParts.add(professional);
    }
    final details = detailParts.isEmpty ? '—' : detailParts.join(' · ');

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Expanded(
            flex: 3,
            child: Row(
              children: [
                _buildAvatar(url: user['avatar_url'] as String?, name: name),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      if (username.isNotEmpty)
                        Text(
                          '@$username',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.textMuted,
                          ),
                        ),
                      if (email.isNotEmpty)
                        Text(
                          email,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 11,
                            color: AppColors.textMuted,
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            flex: 2,
            child: Align(
              alignment: Alignment.centerLeft,
              child: _RoleChip(role: role),
            ),
          ),
          Expanded(
            flex: 2,
            child: Text(
              _formatDateValue(user['created_at'] as String?),
              style: const TextStyle(
                fontSize: 12,
                color: AppColors.textSecondary,
              ),
            ),
          ),
          Expanded(
            flex: 2,
            child: Text(
              details,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 12,
                color: AppColors.textSecondary,
              ),
            ),
          ),
          Expanded(
            flex: 2,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                if (busy)
                  const Padding(
                    padding: EdgeInsets.all(10),
                    child: SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                  )
                else ...[
                  IconButton(
                    tooltip: 'View profile',
                    visualDensity: VisualDensity.compact,
                    onPressed: id.isEmpty
                        ? null
                        : () => goTo(context, '/profile/$id'),
                    icon: const Icon(Icons.person_outline_rounded, size: 20),
                  ),
                  IconButton(
                    tooltip: isSelf
                        ? 'You cannot change your own role'
                        : 'Change role',
                    visualDensity: VisualDensity.compact,
                    onPressed: isSelf || id.isEmpty
                        ? null
                        : () => _changeUserRole(user),
                    icon: const Icon(Icons.manage_accounts_outlined, size: 20),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildUserCard(BuildContext context, Map<String, dynamic> user) {
    final id = user['id'] as String? ?? '';
    final role = UserRole.fromString(user['role'] as String? ?? 'student');
    final busy = _busyUsers.contains(id);
    final isSelf = id == AuthService.instance.currentUser?.id;
    final name = _userDisplayName(user);
    final username = (user['username'] as String?)?.trim() ?? '';
    final email = (user['email'] as String?)?.trim() ?? '';
    final detailParts = <String>[];
    final academicYear = user['academic_year'];
    if (academicYear != null) detailParts.add('Academic year $academicYear');
    final professional = (user['professional_status'] as String?)?.trim();
    if (professional != null && professional.isNotEmpty) {
      detailParts.add(professional);
    }

    return Container(
      padding: const EdgeInsets.all(14),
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
              _buildAvatar(url: user['avatar_url'] as String?, name: name),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                        fontSize: 15,
                      ),
                    ),
                    if (username.isNotEmpty)
                      Text(
                        '@$username',
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.textMuted,
                        ),
                      ),
                  ],
                ),
              ),
              _RoleChip(role: role),
            ],
          ),
          const SizedBox(height: 10),
          if (email.isNotEmpty) _buildInfoLine(Icons.email_outlined, email),
          _buildInfoLine(
            Icons.calendar_today_rounded,
            'Joined ${_formatDateValue(user['created_at'] as String?)}',
          ),
          if (detailParts.isNotEmpty)
            _buildInfoLine(Icons.school_outlined, detailParts.join(' · ')),
          const SizedBox(height: 6),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              if (busy)
                const Padding(
                  padding: EdgeInsets.all(10),
                  child: SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                )
              else ...[
                TextButton.icon(
                  onPressed: id.isEmpty
                      ? null
                      : () => goTo(context, '/profile/$id'),
                  icon: const Icon(Icons.person_outline_rounded, size: 17),
                  label: const Text('View profile'),
                ),
                TextButton.icon(
                  onPressed: isSelf || id.isEmpty
                      ? null
                      : () => _changeUserRole(user),
                  icon: const Icon(Icons.manage_accounts_outlined, size: 17),
                  label: Text(isSelf ? 'Change role (you)' : 'Change role'),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildInfoLine(IconData icon, String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        children: [
          Icon(icon, size: 14, color: AppColors.textMuted),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              text,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 12,
                color: AppColors.textSecondary,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _changeUserRole(Map<String, dynamic> user) async {
    final userId = user['id'] as String?;
    if (userId == null || userId.isEmpty) return;
    if (userId == AuthService.instance.currentUser?.id) {
      _showError('You cannot change your own role');
      return;
    }
    final currentRole = UserRole.fromString(
      user['role'] as String? ?? 'student',
    );
    final selected = await showDialog<UserRole>(
      context: context,
      builder: (dialogContext) => SimpleDialog(
        title: Text('Change role for ${_userDisplayName(user)}'),
        children: UserRole.values.map((role) {
          final isSelected = role == currentRole;
          return SimpleDialogOption(
            onPressed: () => Navigator.of(dialogContext).pop(role),
            child: Row(
              children: [
                Icon(
                  isSelected
                      ? Icons.radio_button_checked_rounded
                      : Icons.radio_button_unchecked_rounded,
                  size: 20,
                  color: isSelected ? AppColors.primary : AppColors.textMuted,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        role.displayName,
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      Text(
                        _roleDescription(role),
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        }).toList(),
      ),
    );
    if (!mounted || selected == null || selected == currentRole) return;
    await _updateUserRole(user, selected);
  }

  Future<void> _updateUserRole(Map<String, dynamic> user, UserRole role) async {
    final userId = user['id'] as String?;
    if (userId == null || userId.isEmpty) return;
    if (userId == AuthService.instance.currentUser?.id) {
      _showError('You cannot change your own role');
      return;
    }
    if (_busyUsers.contains(userId)) return;
    setState(() => _busyUsers.add(userId));
    try {
      await SupabaseService.instance.db
          .from('profiles')
          .update({'role': role.value})
          .eq('id', userId);
      _showSuccess('Role updated to ${role.displayName}');
      await Future.wait([_loadUsers(), _loadStats()]);
    } catch (e) {
      debugPrint('Error updating user role: $e');
      _showError('Could not update the role. Check your admin permissions.');
    } finally {
      if (mounted) setState(() => _busyUsers.remove(userId));
    }
  }

  // ===== CONTENT =====

  Widget _buildContentTab(BuildContext context) {
    final total = _posts.length + _articles.length + _comments.length;
    return _buildTabFrame(
      title: 'Content moderation',
      subtitle:
          '$total item${total == 1 ? '' : 's'} across posts, articles and comments',
      refreshing: _contentLoading,
      onRefresh: _loadContent,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _buildContentFilter(
                  0,
                  'Posts',
                  _posts.length,
                  Icons.forum_rounded,
                ),
                _buildContentFilter(
                  1,
                  'Articles',
                  _articles.length,
                  Icons.description_rounded,
                ),
                _buildContentFilter(
                  2,
                  'Comments',
                  _comments.length,
                  Icons.chat_bubble_outline_rounded,
                ),
              ],
            ),
          ),
          Expanded(
            child: _buildTabContent(
              loading: _contentLoading,
              error: _contentError,
              onRetry: _loadContent,
              isEmpty: total == 0,
              emptyIcon: Icons.content_paste_off_rounded,
              emptyTitle: 'No content yet',
              emptySubtitle:
                  'Posts, articles and comments will appear here for moderation.',
              child: _buildContentList(context),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildContentFilter(
    int index,
    String label,
    int count,
    IconData icon,
  ) {
    final selected = _contentSegment == index;
    return ChoiceChip(
      selected: selected,
      onSelected: (_) => setState(() => _contentSegment = index),
      avatar: Icon(
        icon,
        size: 16,
        color: selected ? AppColors.primary : AppColors.textSecondary,
      ),
      label: Text('$label ($count)'),
      labelStyle: TextStyle(
        fontWeight: FontWeight.w600,
        fontSize: 12,
        color: selected ? AppColors.primary : AppColors.textSecondary,
      ),
      selectedColor: AppColors.primary.withValues(alpha: 0.12),
      backgroundColor: AppColors.surfaceMuted,
      side: BorderSide(
        color: selected
            ? AppColors.primary.withValues(alpha: 0.4)
            : AppColors.border,
      ),
      showCheckmark: false,
      visualDensity: VisualDensity.compact,
    );
  }

  Widget _buildContentList(BuildContext context) {
    if (_contentSegment == 0) {
      if (_posts.isEmpty) {
        return _buildStateMessage(
          icon: Icons.forum_outlined,
          title: 'No posts yet',
          subtitle: 'Community posts will appear here for moderation.',
        );
      }
      return ListView.separated(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
        itemCount: _posts.length,
        separatorBuilder: (_, _) => const SizedBox(height: 10),
        itemBuilder: (context, index) => _buildPostCard(context, _posts[index]),
      );
    }
    if (_contentSegment == 1) {
      if (_articles.isEmpty) {
        return _buildStateMessage(
          icon: Icons.description_outlined,
          title: 'No articles yet',
          subtitle:
              'Articles created by engineers and admins will appear here.',
        );
      }
      return ListView.separated(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
        itemCount: _articles.length,
        separatorBuilder: (_, _) => const SizedBox(height: 10),
        itemBuilder: (context, index) =>
            _buildArticleCard(context, _articles[index]),
      );
    }
    if (_comments.isEmpty) {
      return _buildStateMessage(
        icon: Icons.chat_bubble_outline_rounded,
        title: 'No comments yet',
        subtitle: 'Comments from posts and articles will appear here.',
      );
    }
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
      itemCount: _comments.length,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (context, index) =>
          _buildCommentCard(context, _comments[index]),
    );
  }

  Widget _buildPostCard(BuildContext context, Post post) {
    final busy = _busyContent.contains('post:${post.id}');
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
        boxShadow: AppTheme.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 6,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              _StatusChip(
                label: post.category.displayName,
                color: AppColors.primary,
              ),
              _StatusChip(
                label: post.isPublished ? 'Published' : 'Draft',
                color: post.isPublished ? AppColors.success : AppColors.warning,
              ),
              if (post.isPinned)
                const _StatusChip(label: 'Pinned', color: AppColors.accent),
              Text(
                _formatDateValue(post.createdAt.toIso8601String()),
                style: const TextStyle(
                  fontSize: 11,
                  color: AppColors.textMuted,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            post.title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
          if (post.content.trim().isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              _plainTextPreview(post.content),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 13,
                color: AppColors.textSecondary,
              ),
            ),
          ],
          const SizedBox(height: 8),
          Row(
            children: [
              const Icon(
                Icons.person_outline_rounded,
                size: 14,
                color: AppColors.textMuted,
              ),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  post.authorName ?? 'Unknown author',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textMuted,
                  ),
                ),
              ),
            ],
          ),
          const Divider(height: 20, color: AppColors.border),
          Wrap(
            spacing: 4,
            runSpacing: 4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              TextButton.icon(
                onPressed: busy
                    ? null
                    : () => goTo(context, '/post/${post.id}'),
                icon: const Icon(Icons.open_in_new_rounded, size: 16),
                label: const Text('View'),
              ),
              TextButton.icon(
                onPressed: busy ? null : () => _togglePostPinned(post),
                icon: Icon(
                  post.isPinned
                      ? Icons.push_pin_outlined
                      : Icons.push_pin_rounded,
                  size: 16,
                ),
                label: Text(post.isPinned ? 'Unpin' : 'Pin'),
              ),
              TextButton.icon(
                onPressed: busy ? null : () => _togglePostPublished(post),
                icon: Icon(
                  post.isPublished
                      ? Icons.visibility_off_outlined
                      : Icons.publish_rounded,
                  size: 16,
                ),
                label: Text(post.isPublished ? 'Unpublish' : 'Publish'),
              ),
              TextButton.icon(
                onPressed: busy ? null : () => _deletePost(post),
                style: TextButton.styleFrom(foregroundColor: AppColors.danger),
                icon: busy
                    ? const SizedBox(
                        width: 14,
                        height: 14,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: AppColors.danger,
                        ),
                      )
                    : const Icon(Icons.delete_outline_rounded, size: 16),
                label: const Text('Delete'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildArticleCard(BuildContext context, Article article) {
    final busy = _busyContent.contains('article:${article.id}');
    final statusColor = article.isPublished
        ? AppColors.success
        : AppColors.warning;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
        boxShadow: AppTheme.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 6,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              _StatusChip(
                label: article.category.displayName,
                color: AppColors.primary,
              ),
              _StatusChip(
                label: article.isPublished ? 'Published' : 'Draft',
                color: statusColor,
              ),
              Text(
                _formatDateValue(
                  (article.publishedAt ?? article.createdAt).toIso8601String(),
                ),
                style: const TextStyle(
                  fontSize: 11,
                  color: AppColors.textMuted,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            article.title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
          if (article.content.trim().isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              _plainTextPreview(article.content),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 13,
                color: AppColors.textSecondary,
              ),
            ),
          ],
          const SizedBox(height: 8),
          Row(
            children: [
              const Icon(
                Icons.person_outline_rounded,
                size: 14,
                color: AppColors.textMuted,
              ),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  article.authorName ?? 'Unknown author',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textMuted,
                  ),
                ),
              ),
              if (article.attachments.isNotEmpty) ...[
                const Icon(
                  Icons.attach_file_rounded,
                  size: 14,
                  color: AppColors.textMuted,
                ),
                const SizedBox(width: 2),
                Text(
                  '${article.attachments.length}',
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textMuted,
                  ),
                ),
              ],
            ],
          ),
          const Divider(height: 20, color: AppColors.border),
          Wrap(
            spacing: 4,
            runSpacing: 4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              TextButton.icon(
                onPressed: busy
                    ? null
                    : () => goTo(context, '/article/${article.slug}'),
                icon: const Icon(Icons.open_in_new_rounded, size: 16),
                label: const Text('View'),
              ),
              TextButton.icon(
                onPressed: busy ? null : () => _toggleArticlePublished(article),
                icon: Icon(
                  article.isPublished
                      ? Icons.visibility_off_outlined
                      : Icons.publish_rounded,
                  size: 16,
                ),
                label: Text(article.isPublished ? 'Unpublish' : 'Publish'),
              ),
              TextButton.icon(
                onPressed: busy ? null : () => _deleteArticle(article),
                style: TextButton.styleFrom(foregroundColor: AppColors.danger),
                icon: busy
                    ? const SizedBox(
                        width: 14,
                        height: 14,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: AppColors.danger,
                        ),
                      )
                    : const Icon(Icons.delete_outline_rounded, size: 16),
                label: const Text('Delete'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildCommentCard(BuildContext context, Map<String, dynamic> comment) {
    final id = comment['id'] as String? ?? '';
    final busy = _busyContent.contains('comment:$id');
    final profile = _asMap(comment['profiles']);
    final author = profile == null
        ? 'Unknown author'
        : _userDisplayName(profile);
    final postId = comment['post_id'] as String?;
    final articleId = comment['article_id'] as String?;
    final targetLabel = postId != null
        ? 'Post comment'
        : (articleId != null ? 'Article comment' : 'Comment');

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
        boxShadow: AppTheme.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 6,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              _StatusChip(label: targetLabel, color: AppColors.accent),
              Text(
                _formatDateValue(comment['created_at'] as String?),
                style: const TextStyle(
                  fontSize: 11,
                  color: AppColors.textMuted,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            comment['content'] as String? ?? '',
            maxLines: 4,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 13, color: AppColors.textPrimary),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              _buildAvatar(
                url: profile?['avatar_url'] as String?,
                name: author,
                radius: 12,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  author,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textMuted,
                  ),
                ),
              ),
            ],
          ),
          const Divider(height: 20, color: AppColors.border),
          Wrap(
            spacing: 4,
            runSpacing: 4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              if (postId != null)
                TextButton.icon(
                  onPressed: busy ? null : () => goTo(context, '/post/$postId'),
                  icon: const Icon(Icons.open_in_new_rounded, size: 16),
                  label: const Text('View post'),
                ),
              TextButton.icon(
                onPressed: busy ? null : () => _deleteComment(comment),
                style: TextButton.styleFrom(foregroundColor: AppColors.danger),
                icon: busy
                    ? const SizedBox(
                        width: 14,
                        height: 14,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: AppColors.danger,
                        ),
                      )
                    : const Icon(Icons.delete_outline_rounded, size: 16),
                label: const Text('Delete'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _runContentBusy(
    String key,
    Future<void> Function() action,
  ) async {
    if (_busyContent.contains(key)) return;
    setState(() => _busyContent.add(key));
    try {
      await action();
    } finally {
      if (mounted) setState(() => _busyContent.remove(key));
    }
  }

  Future<void> _togglePostPinned(Post post) async {
    await _runContentBusy('post:${post.id}', () async {
      try {
        await SupabaseService.instance.db
            .from('posts')
            .update({'is_pinned': !post.isPinned})
            .eq('id', post.id);
        _showSuccess(post.isPinned ? 'Post unpinned' : 'Post pinned');
        await _loadContent();
      } catch (e) {
        debugPrint('Error updating post pin: $e');
        _showError('Could not update the post');
      }
    });
  }

  Future<void> _togglePostPublished(Post post) async {
    await _runContentBusy('post:${post.id}', () async {
      try {
        await SupabaseService.instance.db
            .from('posts')
            .update({'is_published': !post.isPublished})
            .eq('id', post.id);
        _showSuccess(post.isPublished ? 'Post unpublished' : 'Post published');
        await _loadContent();
      } catch (e) {
        debugPrint('Error publishing post: $e');
        _showError('Could not update the post');
      }
    });
  }

  Future<void> _deletePost(Post post) async {
    final confirmed = await showDeleteConfirmDialog(
      context,
      title: 'Delete post?',
      message:
          'This will permanently delete "${post.title}" along with its comments and likes.',
    );
    if (confirmed != true || !mounted) return;
    await _runContentBusy('post:${post.id}', () async {
      try {
        await SupabaseService.instance.db
            .from('posts')
            .delete()
            .eq('id', post.id);
        _showSuccess('Post deleted');
        await Future.wait([_loadContent(), _loadStats(), _loadReports()]);
      } catch (e) {
        debugPrint('Error deleting post: $e');
        _showError('Could not delete the post');
      }
    });
  }

  Future<void> _toggleArticlePublished(Article article) async {
    await _runContentBusy('article:${article.id}', () async {
      final ok = await CommunityService.instance.updateArticle(
        article.id,
        isPublished: !article.isPublished,
      );
      if (!mounted) return;
      if (!ok) {
        _showError(
          CommunityService.instance.errorMessage ?? 'Could not update article',
        );
        return;
      }
      _showSuccess(
        article.isPublished ? 'Article unpublished' : 'Article published',
      );
      await _loadContent();
    });
  }

  Future<void> _deleteArticle(Article article) async {
    final confirmed = await showDeleteConfirmDialog(
      context,
      title: 'Delete article?',
      message:
          'This will permanently delete "${article.title}" along with its comments, ratings and attachments.',
    );
    if (confirmed != true || !mounted) return;
    await _runContentBusy('article:${article.id}', () async {
      final ok = await CommunityService.instance.deleteArticle(article.id);
      if (!mounted) return;
      if (!ok) {
        _showError(
          CommunityService.instance.errorMessage ?? 'Could not delete article',
        );
        return;
      }
      _showSuccess('Article deleted');
      await Future.wait([_loadContent(), _loadStats(), _loadReports()]);
    });
  }

  Future<void> _deleteComment(Map<String, dynamic> comment) async {
    final id = comment['id'] as String?;
    if (id == null || id.isEmpty) return;
    final confirmed = await showDeleteConfirmDialog(
      context,
      title: 'Delete comment?',
      message:
          'This will permanently delete the comment and any replies attached to it.',
    );
    if (confirmed != true || !mounted) return;
    await _runContentBusy('comment:$id', () async {
      final ok = await CommunityService.instance.deleteComment(id);
      if (!mounted) return;
      if (!ok) {
        _showError(
          CommunityService.instance.errorMessage ?? 'Could not delete comment',
        );
        return;
      }
      _showSuccess('Comment deleted');
      await Future.wait([_loadContent(), _loadStats(), _loadReports()]);
    });
  }

  // ===== ACADEMIC =====

  Widget _buildAcademicTab(BuildContext context) {
    final years = AcademicService.instance.adminTree;
    return _buildTabFrame(
      title: 'Curriculum',
      subtitle:
          'Manage academic years, semesters, subjects, chapters & lessons',
      refreshing: _curriculumLoading || _academicBusy,
      onRefresh: () => _loadCurriculum(),
      child: Column(
        children: [
          if (_curriculumLoading || _academicBusy)
            const LinearProgressIndicator(minHeight: 2),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    '${years.length} academic year${years.length == 1 ? '' : 's'}',
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                FilledButton.icon(
                  onPressed: _academicBusy ? null : () => _openYearDialog(),
                  icon: const Icon(Icons.add_rounded, size: 18),
                  label: const Text('Add Year'),
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    visualDensity: VisualDensity.compact,
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: _curriculumError != null && years.isEmpty
                ? _buildStateMessage(
                    icon: Icons.error_outline_rounded,
                    iconColor: AppColors.danger,
                    title: 'Could not load curriculum',
                    subtitle: _curriculumError!,
                    actionLabel: 'Try again',
                    onAction: () => _loadCurriculum(),
                  )
                : _curriculumLoading && years.isEmpty
                ? const Center(child: CircularProgressIndicator())
                : years.isEmpty
                ? _buildStateMessage(
                    icon: Icons.school_outlined,
                    title: 'No academic years yet',
                    subtitle:
                        'Create the first academic year to start building the curriculum.',
                    actionLabel: 'Add Year',
                    onAction: _academicBusy ? null : () => _openYearDialog(),
                  )
                : ListView(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                    children: [
                      if (_curriculumError != null)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: Text(
                            _curriculumError!,
                            style: const TextStyle(
                              color: AppColors.danger,
                              fontSize: 12,
                            ),
                          ),
                        ),
                      ...years.map(_buildYearNode),
                    ],
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildYearNode(CurriculumYear node) {
    final year = node.year;
    final id = year.id;
    final expanded = _expandedYears.contains(id);
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _CurriculumRow(
            depth: 0,
            icon: Icons.calendar_month_rounded,
            color: AppColors.primary,
            title: year.title,
            subtitle:
                'Year ${year.yearNumber} · ${node.semesters.length} semester${node.semesters.length == 1 ? '' : 's'}',
            inactive: !year.isActive,
            expandable: true,
            expanded: expanded,
            onToggle: () {
              setState(() {
                if (expanded) {
                  _expandedYears.remove(id);
                } else {
                  _expandedYears.add(id);
                }
              });
            },
            menuItems: [
              _menuItem('add', Icons.add_rounded, 'Add semester'),
              _menuItem('edit', Icons.edit_rounded, 'Edit year'),
              _menuItem('view', Icons.open_in_new_rounded, 'View page'),
              _menuItem(
                'delete',
                Icons.delete_outline_rounded,
                'Delete',
                danger: true,
              ),
            ],
            onMenuSelected: (value) {
              switch (value) {
                case 'add':
                  _openSemesterDialog(yearId: id);
                case 'edit':
                  _openYearDialog(year: year);
                case 'view':
                  goTo(context, '/year/$id');
                case 'delete':
                  _deleteYear(year);
              }
            },
          ),
          if (expanded) ...[
            if (node.semesters.isEmpty)
              _buildEmptyBranch(
                'No semesters yet',
                depth: 1,
                actionLabel: 'Add semester',
                onAction: () => _openSemesterDialog(yearId: id),
              )
            else
              ...node.semesters.map(_buildSemesterNode),
          ],
        ],
      ),
    );
  }

  Widget _buildSemesterNode(CurriculumSemester node) {
    final semester = node.semester;
    final id = semester.id;
    final expanded = _expandedSemesters.contains(id);
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _CurriculumRow(
            depth: 1,
            icon: Icons.view_agenda_rounded,
            color: AppColors.accent,
            title: semester.title,
            subtitle:
                'Semester ${semester.semesterNumber} · ${node.subjects.length} subject${node.subjects.length == 1 ? '' : 's'}',
            inactive: !semester.isActive,
            expandable: true,
            expanded: expanded,
            onToggle: () {
              setState(() {
                if (expanded) {
                  _expandedSemesters.remove(id);
                } else {
                  _expandedSemesters.add(id);
                }
              });
            },
            menuItems: [
              _menuItem('add', Icons.add_rounded, 'Add subject'),
              _menuItem('edit', Icons.edit_rounded, 'Edit semester'),
              _menuItem('view', Icons.open_in_new_rounded, 'View page'),
              _menuItem(
                'delete',
                Icons.delete_outline_rounded,
                'Delete',
                danger: true,
              ),
            ],
            onMenuSelected: (value) {
              switch (value) {
                case 'add':
                  _openSubjectDialog(semesterId: id);
                case 'edit':
                  _openSemesterDialog(
                    yearId: semester.academicYearId,
                    semester: semester,
                  );
                case 'view':
                  goTo(context, '/semester/$id');
                case 'delete':
                  _deleteSemester(semester);
              }
            },
          ),
          if (expanded) ...[
            if (node.subjects.isEmpty)
              _buildEmptyBranch(
                'No subjects yet',
                depth: 2,
                actionLabel: 'Add subject',
                onAction: () => _openSubjectDialog(semesterId: id),
              )
            else
              ...node.subjects.map(_buildSubjectNode),
          ],
        ],
      ),
    );
  }

  Widget _buildSubjectNode(CurriculumSubject node) {
    final subject = node.subject;
    final id = subject.id;
    final expanded = _expandedSubjects.contains(id);
    final code = subject.code?.trim();
    final codePrefix = code == null || code.isEmpty ? '' : '$code · ';
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _CurriculumRow(
            depth: 2,
            icon: Icons.menu_book_rounded,
            color: Colors.deepPurple,
            title: subject.title,
            subtitle:
                '$codePrefix${node.chapters.length} chapter${node.chapters.length == 1 ? '' : 's'}',
            inactive: !subject.isActive,
            expandable: true,
            expanded: expanded,
            onToggle: () {
              setState(() {
                if (expanded) {
                  _expandedSubjects.remove(id);
                } else {
                  _expandedSubjects.add(id);
                }
              });
            },
            menuItems: [
              _menuItem('add', Icons.add_rounded, 'Add chapter'),
              _menuItem('edit', Icons.edit_rounded, 'Edit subject'),
              _menuItem('view', Icons.open_in_new_rounded, 'View page'),
              _menuItem(
                'delete',
                Icons.delete_outline_rounded,
                'Delete',
                danger: true,
              ),
            ],
            onMenuSelected: (value) {
              switch (value) {
                case 'add':
                  _openChapterDialog(subjectId: id);
                case 'edit':
                  _openSubjectDialog(
                    semesterId: subject.semesterId,
                    subject: subject,
                  );
                case 'view':
                  goTo(context, '/subject/$id');
                case 'delete':
                  _deleteSubject(subject);
              }
            },
          ),
          if (expanded) ...[
            if (node.chapters.isEmpty)
              _buildEmptyBranch(
                'No chapters yet',
                depth: 3,
                actionLabel: 'Add chapter',
                onAction: () => _openChapterDialog(subjectId: id),
              )
            else
              ...node.chapters.map(_buildChapterNode),
          ],
        ],
      ),
    );
  }

  Widget _buildChapterNode(CurriculumChapter node) {
    final chapter = node.chapter;
    final id = chapter.id;
    final expanded = _expandedChapters.contains(id);
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _CurriculumRow(
            depth: 3,
            icon: Icons.layers_rounded,
            color: AppColors.success,
            title: chapter.title,
            subtitle:
                'Chapter ${chapter.chapterNumber} · ${node.lessons.length} lesson${node.lessons.length == 1 ? '' : 's'}',
            inactive: !chapter.isActive,
            expandable: true,
            expanded: expanded,
            onToggle: () {
              setState(() {
                if (expanded) {
                  _expandedChapters.remove(id);
                } else {
                  _expandedChapters.add(id);
                }
              });
            },
            menuItems: [
              _menuItem('add', Icons.add_rounded, 'Add lesson'),
              _menuItem('edit', Icons.edit_rounded, 'Edit chapter'),
              _menuItem('view', Icons.open_in_new_rounded, 'View page'),
              _menuItem(
                'delete',
                Icons.delete_outline_rounded,
                'Delete',
                danger: true,
              ),
            ],
            onMenuSelected: (value) {
              switch (value) {
                case 'add':
                  _openLessonDialog(chapterId: id);
                case 'edit':
                  _openChapterDialog(
                    subjectId: chapter.subjectId,
                    chapter: chapter,
                  );
                case 'view':
                  goTo(context, '/chapter/$id');
                case 'delete':
                  _deleteChapter(chapter);
              }
            },
          ),
          if (expanded) ...[
            if (node.lessons.isEmpty)
              _buildEmptyBranch(
                'No lessons yet',
                depth: 4,
                actionLabel: 'Add lesson',
                onAction: () => _openLessonDialog(chapterId: id),
              )
            else
              ...node.lessons.map(_buildLessonNode),
          ],
        ],
      ),
    );
  }

  Widget _buildLessonNode(Lesson lesson) {
    final id = lesson.id;
    final duration = lesson.estimatedDurationMinutes;
    final durationSuffix = duration == null ? '' : ' · $duration min';
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: _CurriculumRow(
        depth: 4,
        icon: Icons.play_circle_outline_rounded,
        color: Colors.teal,
        title: lesson.title,
        subtitle: 'Lesson ${lesson.lessonNumber}$durationSuffix',
        inactive: !lesson.isActive,
        expandable: false,
        expanded: false,
        onToggle: null,
        menuItems: [
          _menuItem('edit', Icons.edit_rounded, 'Edit lesson'),
          _menuItem('view', Icons.open_in_new_rounded, 'View page'),
          _menuItem(
            'delete',
            Icons.delete_outline_rounded,
            'Delete',
            danger: true,
          ),
        ],
        onMenuSelected: (value) {
          switch (value) {
            case 'edit':
              _openLessonDialog(chapterId: lesson.chapterId, lesson: lesson);
            case 'view':
              goTo(context, '/lesson/$id');
            case 'delete':
              _deleteLesson(lesson);
          }
        },
      ),
    );
  }

  Widget _buildEmptyBranch(
    String message, {
    required int depth,
    required String actionLabel,
    required VoidCallback onAction,
  }) {
    return Padding(
      padding: EdgeInsets.only(left: depth * 18.0 + 8, top: 2, bottom: 4),
      child: Row(
        children: [
          Expanded(
            child: Text(
              message,
              style: const TextStyle(
                fontSize: 12,
                color: AppColors.textMuted,
                fontStyle: FontStyle.italic,
              ),
            ),
          ),
          TextButton.icon(
            onPressed: onAction,
            icon: const Icon(Icons.add_rounded, size: 16),
            label: Text(actionLabel, style: const TextStyle(fontSize: 12)),
            style: TextButton.styleFrom(visualDensity: VisualDensity.compact),
          ),
        ],
      ),
    );
  }

  Future<void> _openYearDialog({AcademicYear? year}) async {
    if (_academicBusy) return;
    final saved = await showYearEditorDialog(context, year: year);
    if (!mounted || saved == null) return;
    await _afterCurriculumChange(
      message: year == null ? 'Academic year created' : 'Academic year updated',
      expand: () => _expandedYears.add(saved.id),
    );
  }

  Future<void> _openSemesterDialog({
    required String yearId,
    Semester? semester,
  }) async {
    if (_academicBusy) return;
    final saved = await showSemesterEditorDialog(
      context,
      yearId: yearId,
      semester: semester,
    );
    if (!mounted || saved == null) return;
    await _afterCurriculumChange(
      message: semester == null ? 'Semester created' : 'Semester updated',
      expand: () {
        _expandedYears.add(yearId);
        _expandedSemesters.add(saved.id);
      },
    );
  }

  Future<void> _openSubjectDialog({
    required String semesterId,
    Subject? subject,
  }) async {
    if (_academicBusy) return;
    final saved = await showSubjectEditorDialog(
      context,
      semesterId: semesterId,
      subject: subject,
    );
    if (!mounted || saved == null) return;
    await _afterCurriculumChange(
      message: subject == null ? 'Subject created' : 'Subject updated',
      expand: () {
        _expandForSemester(semesterId);
        _expandedSubjects.add(saved.id);
      },
    );
  }

  Future<void> _openChapterDialog({
    required String subjectId,
    Chapter? chapter,
  }) async {
    if (_academicBusy) return;
    final saved = await showChapterEditorDialog(
      context,
      subjectId: subjectId,
      chapter: chapter,
    );
    if (!mounted || saved == null) return;
    await _afterCurriculumChange(
      message: chapter == null ? 'Chapter created' : 'Chapter updated',
      expand: () {
        _expandForSubject(subjectId);
        _expandedChapters.add(saved.id);
      },
    );
  }

  Future<void> _openLessonDialog({
    required String chapterId,
    Lesson? lesson,
  }) async {
    if (_academicBusy) return;
    final saved = await showLessonEditorDialog(
      context,
      chapterId: chapterId,
      lesson: lesson,
    );
    if (!mounted || saved == null) return;
    await _afterCurriculumChange(
      message: lesson == null ? 'Lesson created' : 'Lesson updated',
      expand: () {
        _expandForChapter(chapterId);
        _expandedChapters.add(saved.chapterId);
      },
    );
  }

  Future<void> _afterCurriculumChange({
    required String message,
    VoidCallback? expand,
  }) async {
    _showSuccess(message);
    await _loadCurriculum();
    if (!mounted) return;
    if (expand != null) {
      setState(expand);
    }
    await _loadStats();
  }

  void _expandForSemester(String semesterId) {
    for (final year in AcademicService.instance.adminTree) {
      for (final semester in year.semesters) {
        if (semester.semester.id == semesterId) {
          _expandedYears.add(year.year.id);
          _expandedSemesters.add(semesterId);
        }
      }
    }
  }

  void _expandForSubject(String subjectId) {
    for (final year in AcademicService.instance.adminTree) {
      for (final semester in year.semesters) {
        for (final subject in semester.subjects) {
          if (subject.subject.id == subjectId) {
            _expandedYears.add(year.year.id);
            _expandedSemesters.add(semester.semester.id);
            _expandedSubjects.add(subjectId);
          }
        }
      }
    }
  }

  void _expandForChapter(String chapterId) {
    for (final year in AcademicService.instance.adminTree) {
      for (final semester in year.semesters) {
        for (final subject in semester.subjects) {
          for (final chapter in subject.chapters) {
            if (chapter.chapter.id == chapterId) {
              _expandedYears.add(year.year.id);
              _expandedSemesters.add(semester.semester.id);
              _expandedSubjects.add(subject.subject.id);
              _expandedChapters.add(chapterId);
            }
          }
        }
      }
    }
  }

  Future<void> _deleteYear(AcademicYear year) {
    return _runAcademicDelete(
      title: 'Delete academic year?',
      message:
          'This will permanently delete "${year.title}" and all semesters, subjects, chapters and lessons inside it.',
      delete: () => AcademicService.instance.deleteYear(year.id),
      cleanup: () => _expandedYears.remove(year.id),
      successMessage: 'Academic year deleted',
    );
  }

  Future<void> _deleteSemester(Semester semester) {
    return _runAcademicDelete(
      title: 'Delete semester?',
      message:
          'This will permanently delete "${semester.title}" and all subjects, chapters and lessons inside it.',
      delete: () => AcademicService.instance.deleteSemester(semester.id),
      cleanup: () => _expandedSemesters.remove(semester.id),
      successMessage: 'Semester deleted',
    );
  }

  Future<void> _deleteSubject(Subject subject) {
    return _runAcademicDelete(
      title: 'Delete subject?',
      message:
          'This will permanently delete "${subject.title}" and all chapters and lessons inside it.',
      delete: () => AcademicService.instance.deleteSubject(subject.id),
      cleanup: () => _expandedSubjects.remove(subject.id),
      successMessage: 'Subject deleted',
    );
  }

  Future<void> _deleteChapter(Chapter chapter) {
    return _runAcademicDelete(
      title: 'Delete chapter?',
      message:
          'This will permanently delete "${chapter.title}" and all lessons inside it.',
      delete: () => AcademicService.instance.deleteChapter(chapter.id),
      cleanup: () => _expandedChapters.remove(chapter.id),
      successMessage: 'Chapter deleted',
    );
  }

  Future<void> _deleteLesson(Lesson lesson) {
    return _runAcademicDelete(
      title: 'Delete lesson?',
      message: 'This will permanently delete "${lesson.title}".',
      delete: () => AcademicService.instance.deleteLesson(lesson.id),
      cleanup: () {},
      successMessage: 'Lesson deleted',
    );
  }

  Future<void> _runAcademicDelete({
    required String title,
    required String message,
    required Future<bool> Function() delete,
    required VoidCallback cleanup,
    required String successMessage,
  }) async {
    if (_academicBusy) return;
    final confirmed = await showDeleteConfirmDialog(
      context,
      title: title,
      message: message,
    );
    if (confirmed != true || !mounted) return;
    setState(() => _academicBusy = true);
    try {
      final ok = await delete();
      if (!mounted) return;
      if (!ok) {
        _showError(
          AcademicService.instance.errorMessage ?? 'Could not delete the item',
        );
        return;
      }
      cleanup();
      await _loadCurriculum();
      if (!mounted) return;
      await _loadStats();
      if (!mounted) return;
      _showSuccess(successMessage);
    } finally {
      if (mounted) setState(() => _academicBusy = false);
    }
  }

  // ===== REPORTS =====

  Widget _buildReportsTab(BuildContext context) {
    return _buildTabFrame(
      title: 'Reports',
      subtitle: _reports.isEmpty
          ? 'No pending reports'
          : '${_reports.length} pending report${_reports.length == 1 ? '' : 's'} awaiting review',
      refreshing: _reportsLoading,
      onRefresh: _loadReports,
      child: _buildTabContent(
        loading: _reportsLoading,
        error: _reportsError,
        onRetry: _loadReports,
        isEmpty: _reports.isEmpty,
        emptyIcon: Icons.verified_user_outlined,
        emptyTitle: 'No pending reports',
        emptySubtitle: 'All reported content has been reviewed.',
        child: ListView.separated(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
          itemCount: _reports.length,
          separatorBuilder: (_, _) => const SizedBox(height: 10),
          itemBuilder: (context, index) =>
              _buildReportCard(context, _reports[index]),
        ),
      ),
    );
  }

  Widget _buildReportCard(BuildContext context, Map<String, dynamic> report) {
    final id = report['id'] as String? ?? '';
    final busy = _busyReports.contains(id);
    final post = _asMap(report['post']);
    final article = _asMap(report['article']);
    final comment = _asMap(report['comment']);
    final reporter = _asMap(report['reporter']);
    final reporterName = reporter == null
        ? 'Unknown reporter'
        : _userDisplayName(reporter);

    final String type;
    final String contentPreview;
    String? viewRoute;
    if (report['post_id'] != null) {
      type = 'Post';
      contentPreview =
          (post?['title'] as String?) ?? 'Deleted or unavailable post';
      viewRoute = '/post/${report['post_id']}';
    } else if (report['article_id'] != null) {
      type = 'Article';
      contentPreview =
          (article?['title'] as String?) ?? 'Deleted or unavailable article';
      final slug = article?['slug'] as String?;
      if (slug != null && slug.isNotEmpty) {
        viewRoute = '/article/$slug';
      }
    } else {
      type = 'Comment';
      contentPreview =
          (comment?['content'] as String?) ?? 'Deleted or unavailable comment';
    }

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
        boxShadow: AppTheme.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 6,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              const _StatusChip(label: 'PENDING', color: AppColors.danger),
              _StatusChip(label: type, color: AppColors.primary),
              Text(
                _formatDateValue(
                  report['created_at'] as String?,
                  withTime: true,
                ),
                style: const TextStyle(
                  fontSize: 11,
                  color: AppColors.textMuted,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            report['reason'] as String? ?? 'No reason provided',
            style: const TextStyle(fontSize: 13, color: AppColors.textPrimary),
          ),
          const SizedBox(height: 6),
          Text(
            'Reported $type: "$contentPreview"',
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 12,
              color: AppColors.textSecondary,
              fontStyle: FontStyle.italic,
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              _buildAvatar(
                url: reporter?['avatar_url'] as String?,
                name: reporterName,
                radius: 12,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Reported by $reporterName',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textMuted,
                  ),
                ),
              ),
            ],
          ),
          const Divider(height: 20, color: AppColors.border),
          Wrap(
            spacing: 4,
            runSpacing: 4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              if (viewRoute != null)
                TextButton.icon(
                  onPressed: busy ? null : () => goTo(context, viewRoute!),
                  icon: const Icon(Icons.open_in_new_rounded, size: 16),
                  label: const Text('View'),
                ),
              TextButton.icon(
                onPressed: busy ? null : () => _resolveReport(id, true),
                style: TextButton.styleFrom(foregroundColor: AppColors.success),
                icon: busy
                    ? const SizedBox(
                        width: 14,
                        height: 14,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.check_circle_outline_rounded, size: 16),
                label: const Text('Resolve'),
              ),
              TextButton.icon(
                onPressed: busy ? null : () => _resolveReport(id, false),
                style: TextButton.styleFrom(foregroundColor: AppColors.warning),
                icon: const Icon(Icons.close_rounded, size: 16),
                label: const Text('Dismiss'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _resolveReport(String reportId, bool resolve) async {
    if (_busyReports.contains(reportId)) return;
    setState(() => _busyReports.add(reportId));
    try {
      await SupabaseService.instance.db
          .from('reports')
          .update({
            'status': resolve ? 'resolved' : 'dismissed',
            'reviewed_by': AuthService.instance.currentUser?.id,
            'reviewed_at': DateTime.now().toUtc().toIso8601String(),
          })
          .eq('id', reportId);
      _showSuccess(resolve ? 'Report resolved' : 'Report dismissed');
      await Future.wait([_loadReports(), _loadStats()]);
    } catch (e) {
      debugPrint('Error updating report: $e');
      _showError('Could not update the report');
    } finally {
      if (mounted) setState(() => _busyReports.remove(reportId));
    }
  }

  // ===== RESOURCES =====

  Widget _buildResourcesTab(BuildContext context) {
    return _buildTabFrame(
      title: 'Pending resources',
      subtitle: _pendingResources.isEmpty
          ? 'No pending resources'
          : '${_pendingResources.length} uploaded resource${_pendingResources.length == 1 ? '' : 's'} awaiting approval',
      refreshing: _resourcesLoading,
      onRefresh: _loadPendingResources,
      child: _buildTabContent(
        loading: _resourcesLoading,
        error: _resourcesError,
        onRetry: _loadPendingResources,
        isEmpty: _pendingResources.isEmpty,
        emptyIcon: Icons.pending_actions_rounded,
        emptyTitle: 'No pending resources',
        emptySubtitle: 'All uploaded resources have been reviewed.',
        child: ListView.separated(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
          itemCount: _pendingResources.length,
          separatorBuilder: (_, _) => const SizedBox(height: 10),
          itemBuilder: (context, index) =>
              _buildResourceCard(context, _pendingResources[index]),
        ),
      ),
    );
  }

  Widget _buildResourceCard(
    BuildContext context,
    Map<String, dynamic> resource,
  ) {
    final id = resource['id'] as String? ?? '';
    final busy = _busyResources.contains(id);
    final uploader = _asMap(resource['uploader']);
    final subject = _asMap(resource['subject']);
    final chapter = _asMap(resource['chapter']);
    final lesson = _asMap(resource['lesson']);
    final uploaderName = uploader == null
        ? 'Unknown uploader'
        : _userDisplayName(uploader);
    final type = ResourceType.fromString(
      resource['resource_type'] as String? ?? '',
    );
    final subjectTitle = subject?['title'] as String?;
    final chapterTitle = chapter?['title'] as String?;
    final lessonTitle = lesson?['title'] as String?;
    final size = _formatBytesValue(resource['file_size']);
    final title = resource['title'] as String? ?? 'Untitled resource';
    final description = (resource['description'] as String?)?.trim();

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
        boxShadow: AppTheme.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 6,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              const _StatusChip(
                label: 'PENDING REVIEW',
                color: AppColors.warning,
              ),
              Text(
                _formatDateValue(
                  resource['created_at'] as String?,
                  withTime: true,
                ),
                style: const TextStyle(
                  fontSize: 11,
                  color: AppColors.textMuted,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
          if (description != null && description.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              description,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 13,
                color: AppColors.textSecondary,
              ),
            ),
          ],
          const SizedBox(height: 10),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              _StatusChip(label: type.displayName, color: AppColors.primary),
              if (subjectTitle != null)
                _StatusChip(label: subjectTitle, color: AppColors.primary),
              if (chapterTitle != null)
                _StatusChip(label: chapterTitle, color: AppColors.primary),
              if (lessonTitle != null)
                _StatusChip(label: lessonTitle, color: AppColors.primary),
              if (size.isNotEmpty)
                _StatusChip(label: size, color: AppColors.textSecondary),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              _buildAvatar(
                url: uploader?['avatar_url'] as String?,
                name: uploaderName,
                radius: 12,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Uploaded by $uploaderName',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textMuted,
                  ),
                ),
              ),
            ],
          ),
          const Divider(height: 20, color: AppColors.border),
          Wrap(
            spacing: 4,
            runSpacing: 4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              TextButton.icon(
                onPressed: busy ? null : () => _openResource(resource),
                icon: const Icon(Icons.open_in_new_rounded, size: 16),
                label: const Text('Open file'),
              ),
              TextButton.icon(
                onPressed: busy
                    ? null
                    : () => _moderateResource(resource, approve: true),
                style: TextButton.styleFrom(foregroundColor: AppColors.success),
                icon: busy
                    ? const SizedBox(
                        width: 14,
                        height: 14,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.check_circle_outline_rounded, size: 16),
                label: const Text('Approve'),
              ),
              TextButton.icon(
                onPressed: busy
                    ? null
                    : () => _moderateResource(resource, approve: false),
                style: TextButton.styleFrom(foregroundColor: AppColors.danger),
                icon: const Icon(Icons.block_rounded, size: 16),
                label: const Text('Reject'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _openResource(Map<String, dynamic> resource) async {
    final path = resource['file_path'] as String?;
    if (path == null || path.trim().isEmpty) {
      _showError('This resource has no file attached');
      return;
    }
    try {
      final url = SupabaseService.instance.storage
          .from(SupabaseConfig.resourcesBucket)
          .getPublicUrl(path.trim());
      final uri = Uri.tryParse(url);
      if (uri == null ||
          !await launchUrl(uri, mode: LaunchMode.externalApplication)) {
        _showError('Could not open the resource file');
      }
    } catch (e) {
      debugPrint('Error opening resource file: $e');
      _showError('Could not open the resource file');
    }
  }

  Future<void> _moderateResource(
    Map<String, dynamic> resource, {
    required bool approve,
  }) async {
    final id = resource['id'] as String?;
    if (id == null || id.isEmpty || _busyResources.contains(id)) return;
    final title = resource['title'] as String? ?? 'this resource';
    if (!approve) {
      final confirmed = await showDeleteConfirmDialog(
        context,
        title: 'Reject resource?',
        message:
            'Reject "$title"? It will be hidden from students and engineers.',
        confirmLabel: 'Reject',
      );
      if (confirmed != true || !mounted) return;
    }
    setState(() => _busyResources.add(id));
    try {
      await SupabaseService.instance.db
          .from('resources')
          .update({'is_approved': approve, 'is_active': approve})
          .eq('id', id);
      _showSuccess(approve ? 'Resource approved' : 'Resource rejected');
      await Future.wait([_loadPendingResources(), _loadStats()]);
    } catch (e) {
      debugPrint('Error moderating resource: $e');
      _showError('Could not update the resource');
    } finally {
      if (mounted) setState(() => _busyResources.remove(id));
    }
  }
}

// ===== SHARED HELPERS & WIDGETS =====

Color _roleColor(UserRole role) {
  switch (role) {
    case UserRole.admin:
      return AppColors.danger;
    case UserRole.engineer:
      return AppColors.success;
    case UserRole.student:
      return AppColors.primary;
  }
}

String _roleDescription(UserRole role) {
  switch (role) {
    case UserRole.student:
      return 'Can read lessons and join discussions';
    case UserRole.engineer:
      return 'Can also upload resources and publish articles';
    case UserRole.admin:
      return 'Full access to management and moderation';
  }
}

String _formatDateValue(String? value, {bool withTime = false}) {
  if (value == null || value.isEmpty) return '—';
  try {
    final date = DateTime.parse(value).toLocal();
    final base = '${date.day}/${date.month}/${date.year}';
    if (!withTime) return base;
    final hour = date.hour.toString().padLeft(2, '0');
    final minute = date.minute.toString().padLeft(2, '0');
    return '$base $hour:$minute';
  } catch (_) {
    return value;
  }
}

String _formatBytesValue(dynamic value) {
  final bytes = value is num ? value.toInt() : int.tryParse('${value ?? ''}');
  if (bytes == null || bytes <= 0) return '';
  if (bytes < 1024) return '$bytes B';
  if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
  return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
}

String _plainTextPreview(String content) {
  return content
      .replaceAll(RegExp(r'```[\s\S]*?```'), ' ')
      .replaceAll(RegExp(r'[#>*_`~]+'), ' ')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
}

PopupMenuItem<String> _menuItem(
  String value,
  IconData icon,
  String label, {
  bool danger = false,
}) {
  final color = danger ? AppColors.danger : AppColors.textPrimary;
  return PopupMenuItem<String>(
    value: value,
    child: Row(
      children: [
        Icon(icon, size: 18, color: color),
        const SizedBox(width: 10),
        Text(
          label,
          style: TextStyle(color: color, fontWeight: FontWeight.w500),
        ),
      ],
    ),
  );
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.title,
    required this.value,
    required this.subtitle,
    required this.icon,
    required this.color,
    this.isAlert = false,
  });

  final String title;
  final String value;
  final String subtitle;
  final IconData icon;
  final Color color;
  final bool isAlert;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isAlert ? color.withValues(alpha: 0.5) : AppColors.border,
          width: isAlert ? 2 : 1,
        ),
        boxShadow: AppTheme.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: color, size: 22),
              ),
              const Spacer(),
              if (isAlert)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    'ALERT',
                    style: TextStyle(
                      color: color,
                      fontWeight: FontWeight.w700,
                      fontSize: 10,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            value,
            style: Theme.of(context).textTheme.headlineMedium?.copyWith(
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              fontWeight: FontWeight.w600,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: isAlert ? color : AppColors.textMuted,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _StatusChip extends StatelessWidget {
  const _StatusChip({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          color: color,
          fontWeight: FontWeight.w700,
          fontSize: 10.5,
          letterSpacing: 0.2,
        ),
      ),
    );
  }
}

class _RoleChip extends StatelessWidget {
  const _RoleChip({required this.role});

  final UserRole role;

  @override
  Widget build(BuildContext context) {
    final color = _roleColor(role);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        role.displayName,
        style: TextStyle(
          color: color,
          fontWeight: FontWeight.w700,
          fontSize: 11,
        ),
      ),
    );
  }
}

class _CurriculumRow extends StatelessWidget {
  const _CurriculumRow({
    required this.depth,
    required this.icon,
    required this.color,
    required this.title,
    required this.subtitle,
    required this.expanded,
    required this.expandable,
    required this.onToggle,
    required this.menuItems,
    required this.onMenuSelected,
    this.inactive = false,
  });

  final int depth;
  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;
  final bool expanded;
  final bool expandable;
  final VoidCallback? onToggle;
  final List<PopupMenuEntry<String>> menuItems;
  final ValueChanged<String> onMenuSelected;
  final bool inactive;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: EdgeInsets.only(left: depth * 18.0),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          if (expandable && onToggle != null)
            InkWell(
              borderRadius: BorderRadius.circular(10),
              onTap: onToggle,
              child: Padding(
                padding: const EdgeInsets.all(10),
                child: Icon(
                  expanded
                      ? Icons.expand_more_rounded
                      : Icons.chevron_right_rounded,
                  size: 20,
                  color: AppColors.textMuted,
                ),
              ),
            )
          else
            const SizedBox(width: 12),
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, size: 17, color: color),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: InkWell(
              onTap: expandable ? onToggle : null,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ),
                        if (inactive)
                          const Padding(
                            padding: EdgeInsets.only(left: 8),
                            child: _StatusChip(
                              label: 'Inactive',
                              color: AppColors.textMuted,
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 11.5,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          PopupMenuButton<String>(
            tooltip: 'Actions',
            padding: EdgeInsets.zero,
            icon: const Icon(
              Icons.more_vert_rounded,
              size: 20,
              color: AppColors.textSecondary,
            ),
            onSelected: onMenuSelected,
            itemBuilder: (_) => menuItems,
          ),
        ],
      ),
    );
  }
}
