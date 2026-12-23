import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../theme.dart';
import '../../../models/academic.dart';
import '../../../models/user_profile.dart';
import '../../../services/auth_service.dart';
import '../../../services/academic_service.dart';
import '../../../services/supabase_service.dart';
import '../../../widgets/site_scaffold.dart';
import '../../../widgets/responsive.dart';
import '../../../widgets/buttons.dart';

class AdminDashboardScreen extends StatefulWidget {
  const AdminDashboardScreen({super.key});

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  Map<String, int> _stats = {};

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 5, vsync: this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadStats();
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadStats() async {
    try {
      final db = SupabaseService.instance.db;

      final usersSnapshot = await db.from('profiles').select('id');
      final postsSnapshot = await db.from('posts').select('id');
      final articlesSnapshot = await db.from('articles').select('id');
      final resourcesSnapshot = await db.from('resources').select('id');
      final pendingReportsSnapshot = await db
          .from('reports')
          .select('id')
          .eq('status', 'pending');
      final pendingResourcesSnapshot = await db
          .from('resources')
          .select('id')
          .eq('status', 'pending');
      final subjectsSnapshot = await db.from('subjects').select('id');
      final lessonsSnapshot = await db.from('lessons').select('id');

      if (mounted) {
        setState(() {
          _stats = {
            'users': usersSnapshot.length,
            'posts': postsSnapshot.length,
            'articles': articlesSnapshot.length,
            'resources': resourcesSnapshot.length,
            'pending_reports': pendingReportsSnapshot.length,
            'pending_resources': pendingResourcesSnapshot.length,
            'subjects': subjectsSnapshot.length,
            'lessons': lessonsSnapshot.length,
          };
        });
      }
    } catch (e) {
      debugPrint('Error loading admin stats: $e');
    }
  }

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
                        Icon(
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
                    // Header
                    Row(
                      children: [
                        Icon(
                          Icons.admin_panel_settings_rounded,
                          size: 32,
                          color: Colors.red[600],
                        ),
                        const SizedBox(width: 12),
                        Text(
                          'Admin Dashboard',
                          style: Theme.of(context).textTheme.displaySmall
                              ?.copyWith(
                                fontWeight: FontWeight.w800,
                                color: AppColors.textPrimary,
                              ),
                        ),
                        const Spacer(),
                        GradientButton(
                          label: 'Refresh Stats',
                          icon: Icons.refresh_rounded,
                          onPressed: _loadStats,
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Manage the platform and moderate content',
                      style: Theme.of(context).textTheme.bodyLarge
                          ?.copyWith(color: AppColors.textSecondary),
                    ),
                    const SizedBox(height: 32),

                    // Stats Cards
                    _buildStatsGrid(context),
                    const SizedBox(height: 32),

                    // Tabs
                    _buildTabs(context),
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
    final stats = [
      _StatCard(
        title: 'Total Users',
        value: _stats['users']?.toString() ?? '0',
        icon: Icons.people_rounded,
        color: AppColors.primary,
        trend: '+12%',
      ),
      _StatCard(
        title: 'Posts',
        value: _stats['posts']?.toString() ?? '0',
        icon: Icons.article_rounded,
        color: Colors.blue,
        trend: '+5%',
      ),
      _StatCard(
        title: 'Articles',
        value: _stats['articles']?.toString() ?? '0',
        icon: Icons.description_rounded,
        color: Colors.green,
        trend: '+8%',
      ),
      _StatCard(
        title: 'Resources',
        value: _stats['resources']?.toString() ?? '0',
        icon: Icons.insert_drive_file_rounded,
        color: Colors.orange,
        trend: '+3%',
      ),
      _StatCard(
        title: 'Subjects',
        value: _stats['subjects']?.toString() ?? '0',
        icon: Icons.book_rounded,
        color: Colors.purple,
        trend: '+2%',
      ),
      _StatCard(
        title: 'Lessons',
        value: _stats['lessons']?.toString() ?? '0',
        icon: Icons.play_circle_outline_rounded,
        color: Colors.teal,
        trend: '+7%',
      ),
      _StatCard(
        title: 'Pending Reports',
        value: _stats['pending_reports']?.toString() ?? '0',
        icon: Icons.flag_rounded,
        color: Colors.red,
        trend: _stats['pending_reports']! > 0 ? 'Needs review' : 'All clear',
        isAlert: _stats['pending_reports']! > 0,
      ),
      _StatCard(
        title: 'Pending Resources',
        value: _stats['pending_resources']?.toString() ?? '0',
        icon: Icons.pending_actions_rounded,
        color: Colors.amber[700]!,
        trend: _stats['pending_resources']! > 0 ? 'Needs review' : 'All clear',
        isAlert: _stats['pending_resources']! > 0,
      ),
    ];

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
            childAspectRatio: 1.3,
            crossAxisSpacing: 20,
            mainAxisSpacing: 20,
          ),
          itemCount: stats.length,
          itemBuilder: (context, index) => stats[index],
        );
      },
    );
  }

  Widget _buildTabs(BuildContext context) {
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
              fontSize: 13,
            ),
            unselectedLabelStyle: const TextStyle(
              fontWeight: FontWeight.w500,
              fontSize: 13,
            ),
            isScrollable: true,
            tabs: const [
              Tab(text: 'Users'),
              Tab(text: 'Content'),
              Tab(text: 'Academic'),
              Tab(text: 'Reports'),
              Tab(text: 'Resources'),
            ],
          ),
        ),

        // Tab content
        Container(
          constraints: const BoxConstraints(minHeight: 500),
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

  Widget _buildUsersTab(BuildContext context) {
    return FutureBuilder<List<Map<String, dynamic>>>(
      future: _loadUsers(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        if (snapshot.hasError) {
          return _buildErrorTab(context, snapshot.error.toString());
        }

        final users = snapshot.data ?? [];

        return LayoutBuilder(
          builder: (context, constraints) {
            final isMobile = constraints.maxWidth < 768;

            if (isMobile) {
              return ListView.separated(
                padding: const EdgeInsets.all(16),
                itemCount: users.length,
                separatorBuilder: (_, _) => const SizedBox(height: 12),
                itemBuilder: (context, index) => _UserCard(user: users[index]),
              );
            }

            // Table view for desktop
            return Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  // Table header
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceMuted,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: [
                        const Expanded(
                          flex: 3,
                          child: Text(
                            'User',
                            style: TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ),
                        const Expanded(
                          flex: 2,
                          child: Text(
                            'Role',
                            style: TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ),
                        const Expanded(
                          flex: 2,
                          child: Text(
                            'Joined',
                            style: TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ),
                        const Expanded(
                          flex: 2,
                          child: Text(
                            'Activity',
                            style: TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ),
                        const Expanded(
                          child: Text(
                            'Actions',
                            style: TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                  // Table rows
                  Expanded(
                    child: ListView.separated(
                      itemCount: users.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 4),
                      itemBuilder: (context, index) =>
                          _UserTableRow(user: users[index]),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Future<List<Map<String, dynamic>>> _loadUsers() async {
    try {
      final response = await SupabaseService.instance.db
          .from('profiles')
          .select(
            'id, email, username, full_name, avatar_url, role, academic_year, professional_status, created_at',
          )
          .order('created_at', ascending: false)
          .limit(100);

      return List<Map<String, dynamic>>.from(response);
    } catch (e) {
      debugPrint('Error loading users: $e');
      return [];
    }
  }

  Widget _buildContentTab(BuildContext context) {
    return _buildEmptyTab(
      context,
      icon: Icons.content_paste_rounded,
      title: 'Content Moderation',
      subtitle: 'Manage posts, articles, and comments',
      action: TextButton.icon(
        icon: const Icon(Icons.assignment_rounded),
        label: const Text('Open Moderation Queue'),
        onPressed: () {},
      ),
    );
  }

  Widget _buildAcademicTab(BuildContext context) {
    return Consumer<AcademicService>(
      builder: (context, academicService, _) {
        return LayoutBuilder(
          builder: (context, constraints) {
            final isMobile = constraints.maxWidth < 768;

            if (isMobile) {
              return Column(
                children: [_buildAcademicYearsList(context, academicService)],
              );
            }

            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  flex: 2,
                  child: _buildAcademicYearsList(context, academicService),
                ),
                const SizedBox(width: 24),
                Expanded(
                  flex: 3,
                  child: _buildAcademicDetails(context, academicService),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Widget _buildAcademicYearsList(
    BuildContext context,
    AcademicService academicService,
  ) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
        boxShadow: AppTheme.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Text(
                  'Academic Years',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                const Spacer(),
                IconButton(
                  icon: Icon(Icons.add_rounded, color: AppColors.primary),
                  onPressed: () =>
                      _showAddAcademicYearDialog(context, academicService),
                  tooltip: 'Add Year',
                ),
              ],
            ),
          ),
          Divider(height: 1, color: AppColors.border),
          Expanded(
            child: ListView.separated(
              itemCount: academicService.years.length,
              separatorBuilder: (_, _) =>
                  Divider(height: 1, color: AppColors.border),
              itemBuilder: (context, index) {
                final year = academicService.years[index];
                return ListTile(
                  leading: CircleAvatar(
                    backgroundColor: AppColors.primary.withValues(alpha: 0.1),
                    child: Text(
                      '${year.yearNumber}',
                      style: TextStyle(
                        color: AppColors.primary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  title: Text(year.title),
                  subtitle: Text(
                    '${year.description.isEmpty ? 'No description' : year.description} • Order: ${year.displayOrder}',
                  ),
                  trailing: PopupMenuButton(
                    itemBuilder: (context) => [
                      const PopupMenuItem(value: 'edit', child: Text('Edit')),
                      const PopupMenuItem(
                        value: 'delete',
                        child: Text('Delete'),
                      ),
                    ],
                    onSelected: (value) {
                      if (value == 'edit') {
                        _showEditAcademicYearDialog(
                          context,
                          academicService,
                          year,
                        );
                      } else if (value == 'delete') {
                        _confirmDeleteAcademicYear(
                          context,
                          academicService,
                          year,
                        );
                      }
                    },
                  ),
                  onTap: () {
                    // Select this year
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAcademicDetails(
    BuildContext context,
    AcademicService academicService,
  ) {
    return Container(
      padding: const EdgeInsets.all(24),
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
            'Academic Structure Management',
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 24),
          _AdminActionCard(
            icon: Icons.school_rounded,
            title: 'Manage Academic Years',
            subtitle: 'Add, edit, or remove academic years',
            onTap: () => _showAddAcademicYearDialog(context, academicService),
          ),
          const SizedBox(height: 16),
          _AdminActionCard(
            icon: Icons.calendar_today_rounded,
            title: 'Manage Semesters',
            subtitle: 'Configure semesters for each year',
            onTap: () {},
          ),
          const SizedBox(height: 16),
          _AdminActionCard(
            icon: Icons.book_rounded,
            title: 'Manage Subjects',
            subtitle: 'Add subjects to semesters',
            onTap: () {},
          ),
          const SizedBox(height: 16),
          _AdminActionCard(
            icon: Icons.menu_book_rounded,
            title: 'Manage Chapters & Lessons',
            subtitle: 'Build the curriculum structure',
            onTap: () {},
          ),
          const SizedBox(height: 16),
          _AdminActionCard(
            icon: Icons.play_circle_outline_rounded,
            title: 'Lesson Content Editor',
            subtitle: 'Create and edit lesson content',
            onTap: () {},
          ),
        ],
      ),
    );
  }

  Widget _buildReportsTab(BuildContext context) {
    return FutureBuilder<List<Map<String, dynamic>>>(
      future: _loadReports(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        if (snapshot.hasError) {
          return _buildErrorTab(context, snapshot.error.toString());
        }

        final reports = snapshot.data ?? [];

        if (reports.isEmpty) {
          return _buildEmptyTab(
            context,
            icon: Icons.flag_outlined,
            title: 'No pending reports',
            subtitle: 'All reported content has been reviewed',
          );
        }

        return ListView.separated(
          padding: const EdgeInsets.all(16),
          itemCount: reports.length,
          separatorBuilder: (_, _) => const SizedBox(height: 12),
          itemBuilder: (context, index) => _ReportCard(report: reports[index]),
        );
      },
    );
  }

  Future<List<Map<String, dynamic>>> _loadReports() async {
    try {
      final response = await SupabaseService.instance.db
          .from('reports')
          .select('''
            *,
            reporter:profiles!reporter_id(username, full_name, avatar_url),
            post:posts(id, title, author_id),
            comment:comments(id, content, author_id),
            article:articles(id, title, author_id)
          ''')
          .eq('status', 'pending')
          .order('created_at', ascending: false)
          .limit(50);

      return List<Map<String, dynamic>>.from(response);
    } catch (e) {
      debugPrint('Error loading reports: $e');
      return [];
    }
  }

  Widget _buildResourcesTab(BuildContext context) {
    return FutureBuilder<List<Map<String, dynamic>>>(
      future: _loadPendingResources(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        if (snapshot.hasError) {
          return _buildErrorTab(context, snapshot.error.toString());
        }

        final resources = snapshot.data ?? [];

        if (resources.isEmpty) {
          return _buildEmptyTab(
            context,
            icon: Icons.pending_actions_rounded,
            title: 'No pending resources',
            subtitle: 'All uploaded resources have been reviewed',
          );
        }

        return ListView.separated(
          padding: const EdgeInsets.all(16),
          itemCount: resources.length,
          separatorBuilder: (_, _) => const SizedBox(height: 12),
          itemBuilder: (context, index) =>
              _PendingResourceCard(resource: resources[index]),
        );
      },
    );
  }

  Future<List<Map<String, dynamic>>> _loadPendingResources() async {
    try {
      final response = await SupabaseService.instance.db
          .from('resources')
          .select('''
            *,
            uploader:profiles!uploader_id(username, full_name, avatar_url)
          ''')
          .eq('status', 'pending')
          .order('created_at', ascending: false)
          .limit(50);

      return List<Map<String, dynamic>>.from(response);
    } catch (e) {
      debugPrint('Error loading pending resources: $e');
      return [];
    }
  }

  Widget _buildEmptyTab(
    BuildContext context, {
    required IconData icon,
    required String title,
    required String subtitle,
    Widget? action,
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
            if (action != null) ...[const SizedBox(height: 24), action],
          ],
        ),
      ),
    );
  }

  Widget _buildErrorTab(BuildContext context, String error) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(64),
        child: Column(
          children: [
            Icon(
              Icons.error_outline_rounded,
              size: 64,
              color: AppColors.danger,
            ),
            const SizedBox(height: 16),
            Text(
              'Error loading data',
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                color: AppColors.danger,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              error,
              style: Theme.of(context).textTheme.bodyLarge
                  ?.copyWith(color: AppColors.textMuted),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  void _showAddAcademicYearDialog(
    BuildContext context,
    AcademicService academicService,
  ) {
    final titleController = TextEditingController();
    final descController = TextEditingController();

    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Add Academic Year'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: titleController,
              decoration: const InputDecoration(
                labelText: 'Title (e.g., Year 1)',
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: descController,
              decoration: const InputDecoration(labelText: 'Description'),
              maxLines: 3,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () async {
              Navigator.of(context).pop();
              await academicService.createYear(titleController.text);
              _loadStats();
            },
            child: const Text('Create'),
          ),
        ],
      ),
    );
  }

  void _showEditAcademicYearDialog(
    BuildContext context,
    AcademicService academicService,
    AcademicYear year,
  ) {
    final titleController = TextEditingController(text: year.title);
    final descController = TextEditingController(text: year.description);

    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Edit Academic Year'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: titleController,
              decoration: const InputDecoration(labelText: 'Title'),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: descController,
              decoration: const InputDecoration(labelText: 'Description'),
              maxLines: 3,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () async {
              Navigator.of(context).pop();
              final updatedYear = AcademicYear(
                id: year.id,
                yearNumber: year.yearNumber,
                title: titleController.text,
                description: descController.text,
                isActive: year.isActive,
                displayOrder: year.displayOrder,
              );
              await academicService.updateYear(updatedYear);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  void _confirmDeleteAcademicYear(
    BuildContext context,
    AcademicService academicService,
    AcademicYear year,
  ) {
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Academic Year'),
        content: Text(
          'Are you sure you want to delete "${year.title}"? This will also delete all semesters, subjects, chapters, and lessons within it.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () async {
              Navigator.of(context).pop();
              await academicService.deleteYear(year.id);
            },
            style: FilledButton.styleFrom(backgroundColor: AppColors.danger),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;
  final Color color;
  final String trend;
  final bool isAlert;

  const _StatCard({
    required this.title,
    required this.value,
    required this.icon,
    required this.color,
    required this.trend,
    this.isAlert = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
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
                child: Icon(icon, color: color, size: 24),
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
          const SizedBox(height: 16),
          Text(
            value,
            style: Theme.of(context).textTheme.displaySmall?.copyWith(
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            title,
            style: Theme.of(context).textTheme.bodyMedium
                ?.copyWith(color: AppColors.textSecondary),
          ),
          const Spacer(),
          Text(
            trend,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: isAlert
                  ? color
                  : (trend.startsWith('+')
                        ? Colors.green[700]
                        : AppColors.textMuted),
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _UserCard extends StatelessWidget {
  final Map<String, dynamic> user;

  const _UserCard({required this.user});

  @override
  Widget build(BuildContext context) {
    final role = UserRole.fromString(user['role'] as String? ?? 'student');
    final color = _getRoleColor(role);

    return Container(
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
              CircleAvatar(
                radius: 24,
                backgroundColor: AppColors.primary.withValues(alpha: 0.1),
                backgroundImage: user['avatar_url'] != null
                    ? NetworkImage(user['avatar_url'] as String)
                    : null,
                child: user['avatar_url'] == null
                    ? Text(
                        (user['full_name'] as String? ??
                                user['username'] as String? ??
                                user['email'] as String? ??
                                'U')[0]
                            .toUpperCase(),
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
                      user['full_name'] as String? ??
                          user['username'] as String? ??
                          'Unknown',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    Text(
                      '@${user['username'] as String? ?? ''}',
                      style: Theme.of(context).textTheme.bodySmall
                          ?.copyWith(color: AppColors.textMuted),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  role.displayName,
                  style: TextStyle(
                    color: color,
                    fontWeight: FontWeight.w700,
                    fontSize: 12,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Icon(Icons.email_outlined, size: 14, color: AppColors.textMuted),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  user['email'] as String? ?? '',
                  style: Theme.of(context).textTheme.bodySmall
                      ?.copyWith(color: AppColors.textSecondary),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              Icon(
                Icons.calendar_today_rounded,
                size: 14,
                color: AppColors.textMuted,
              ),
              const SizedBox(width: 6),
              Text(
                'Joined ${_formatDate(user['created_at'] as String)}',
                style: Theme.of(context).textTheme.bodySmall
                    ?.copyWith(color: AppColors.textMuted),
              ),
              const Spacer(),
              TextButton(
                onPressed: () => _showUserActions(context, user),
                child: const Text('Actions'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _showUserActions(BuildContext context, Map<String, dynamic> user) {
    showModalBottomSheet(
      context: context,
      builder: (context) => Container(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.edit_rounded),
              title: const Text('Change Role'),
              onTap: () {
                Navigator.of(context).pop();
                _showChangeRoleDialog(context, user);
              },
            ),
            ListTile(
              leading: const Icon(Icons.block_rounded, color: Colors.red),
              title: const Text(
                'Ban User',
                style: TextStyle(color: Colors.red),
              ),
              onTap: () {
                Navigator.of(context).pop();
                _confirmBanUser(context, user);
              },
            ),
            ListTile(
              leading: const Icon(Icons.delete_rounded, color: Colors.red),
              title: const Text(
                'Delete Account',
                style: TextStyle(color: Colors.red),
              ),
              onTap: () {
                Navigator.of(context).pop();
                _confirmDeleteUser(context, user);
              },
            ),
          ],
        ),
      ),
    );
  }

  void _showChangeRoleDialog(BuildContext context, Map<String, dynamic> user) {
    final currentRole = UserRole.fromString(
      user['role'] as String? ?? 'student',
    );

    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Change User Role'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: UserRole.values.map((role) {
            return RadioListTile<UserRole>(
              value: role,
              groupValue: currentRole,
              title: Text(role.displayName),
              onChanged: (value) async {
                Navigator.of(context).pop();
                await _updateUserRole(user['id'] as String, value!);
              },
            );
          }).toList(),
        ),
      ),
    );
  }

  Future<void> _updateUserRole(String userId, UserRole role) async {
    try {
      await SupabaseService.instance.db
          .from('profiles')
          .update({'role': role.value})
          .eq('id', userId);
    } catch (e) {
      debugPrint('Error updating role: $e');
    }
  }

  void _confirmBanUser(BuildContext context, Map<String, dynamic> user) {
    // Implementation
  }

  void _confirmDeleteUser(BuildContext context, Map<String, dynamic> user) {
    // Implementation
  }

  Color _getRoleColor(UserRole role) {
    switch (role) {
      case UserRole.admin:
        return Colors.red;
      case UserRole.engineer:
        return Colors.green;
      case UserRole.student:
        return AppColors.primary;
    }
  }

  String _formatDate(String dateStr) {
    try {
      final date = DateTime.parse(dateStr);
      return '${date.day}/${date.month}/${date.year}';
    } catch (_) {
      return dateStr;
    }
  }
}

class _UserTableRow extends StatelessWidget {
  final Map<String, dynamic> user;

  const _UserTableRow({required this.user});

  @override
  Widget build(BuildContext context) {
    final role = UserRole.fromString(user['role'] as String? ?? 'student');
    final color = _getRoleColor(role);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Expanded(
            flex: 3,
            child: Row(
              children: [
                CircleAvatar(
                  radius: 18,
                  backgroundColor: AppColors.primary.withValues(alpha: 0.1),
                  backgroundImage: user['avatar_url'] != null
                      ? NetworkImage(user['avatar_url'] as String)
                      : null,
                  child: user['avatar_url'] == null
                      ? Text(
                          (user['full_name'] as String? ??
                                  user['username'] as String? ??
                                  'U')[0]
                              .toUpperCase(),
                          style: TextStyle(
                            color: AppColors.primary,
                            fontWeight: FontWeight.w700,
                            fontSize: 12,
                          ),
                        )
                      : null,
                ),
                const SizedBox(width: 12),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      user['full_name'] as String? ??
                          user['username'] as String? ??
                          'Unknown',
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    Text(
                      '@${user['username'] as String? ?? ''}',
                      style: Theme.of(context).textTheme.bodySmall
                          ?.copyWith(color: AppColors.textMuted),
                    ),
                  ],
                ),
              ],
            ),
          ),
          Expanded(
            flex: 2,
            child: Container(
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
                  fontSize: 12,
                ),
                textAlign: TextAlign.center,
              ),
            ),
          ),
          Expanded(
            flex: 2,
            child: Text(
              _formatDate(user['created_at'] as String),
              style: Theme.of(context).textTheme.bodySmall
                  ?.copyWith(color: AppColors.textSecondary),
            ),
          ),
          Expanded(
            flex: 2,
            child: Text(
              _getLastActivity(user),
              style: Theme.of(context).textTheme.bodySmall
                  ?.copyWith(color: AppColors.textMuted),
            ),
          ),
          Expanded(
            child: PopupMenuButton(
              itemBuilder: (context) => [
                const PopupMenuItem(value: 'role', child: Text('Change Role')),
                const PopupMenuItem(value: 'ban', child: Text('Ban User')),
                const PopupMenuItem(value: 'delete', child: Text('Delete')),
              ],
              onSelected: (value) {
                if (value == 'role') _showUserActions(context, user);
              },
            ),
          ),
        ],
      ),
    );
  }

  void _showUserActions(BuildContext context, Map<String, dynamic> user) {
    // Implementation
  }

  String _formatDate(String dateStr) {
    try {
      final date = DateTime.parse(dateStr);
      return '${date.day}/${date.month}/${date.year}';
    } catch (_) {
      return dateStr;
    }
  }

  String _getLastActivity(Map<String, dynamic> user) {
    // Would need to query last activity
    return 'Unknown';
  }

  Color _getRoleColor(UserRole role) {
    switch (role) {
      case UserRole.admin:
        return Colors.red;
      case UserRole.engineer:
        return Colors.green;
      case UserRole.student:
        return AppColors.primary;
    }
  }
}

class _ReportCard extends StatelessWidget {
  final Map<String, dynamic> report;

  const _ReportCard({required this.report});

  @override
  Widget build(BuildContext context) {
    final reportedType = report['post_id'] != null
        ? 'Post'
        : report['comment_id'] != null
        ? 'Comment'
        : 'Article';
    final reportedContent =
        report['post']?['title'] ??
        report['comment']?['content'] ??
        report['article']?['title'] ??
        'Unknown';

    return Container(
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
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.red.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  'PENDING',
                  style: TextStyle(
                    color: Colors.red[700],
                    fontWeight: FontWeight.w700,
                    fontSize: 11,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                reportedType,
                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  color: AppColors.primary,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const Spacer(),
              Text(
                _formatDate(report['created_at'] as String),
                style: Theme.of(context).textTheme.bodySmall
                    ?.copyWith(color: AppColors.textMuted),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            report['reason'] as String,
            style: Theme.of(context).textTheme.bodyMedium
                ?.copyWith(color: AppColors.textPrimary),
          ),
          const SizedBox(height: 8),
          Text(
            'Reported content: "$reportedContent"',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: AppColors.textSecondary,
              fontStyle: FontStyle.italic,
            ),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              CircleAvatar(
                radius: 14,
                backgroundColor: AppColors.primary.withValues(alpha: 0.1),
                backgroundImage: report['reporter']?['avatar_url'] != null
                    ? NetworkImage(report['reporter']['avatar_url'] as String)
                    : null,
                child: report['reporter']?['avatar_url'] == null
                    ? Text(
                        (report['reporter']?['full_name'] as String? ?? 'U')[0]
                            .toUpperCase(),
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
                  'Reported by ${report['reporter']?['full_name'] as String? ?? report['reporter']?['username'] as String? ?? 'Unknown'}',
                  style: Theme.of(context).textTheme.bodySmall
                      ?.copyWith(color: AppColors.textMuted),
                ),
              ),
              TextButton(
                onPressed: () => _resolveReport(context, true),
                style: TextButton.styleFrom(foregroundColor: Colors.green[700]),
                child: const Text('Resolve'),
              ),
              TextButton(
                onPressed: () => _resolveReport(context, false),
                style: TextButton.styleFrom(
                  foregroundColor: Colors.orange[700],
                ),
                child: const Text('Dismiss'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _resolveReport(BuildContext context, bool resolved) async {
    try {
      await SupabaseService.instance.db
          .from('reports')
          .update({
            'status': resolved ? 'resolved' : 'dismissed',
            'reviewed_by': AuthService.instance.currentUser!.id,
            'reviewed_at': DateTime.now().toIso8601String(),
          })
          .eq('id', report['id'] as String);

      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(resolved ? 'Report resolved' : 'Report dismissed'),
            backgroundColor: resolved ? Colors.green : Colors.orange,
          ),
        );
      }
    } catch (e) {
      debugPrint('Error resolving report: $e');
    }
  }

  String _formatDate(String dateStr) {
    try {
      final date = DateTime.parse(dateStr);
      return '${date.day}/${date.month}/${date.year} ${date.hour}:${date.minute.toString().padLeft(2, '0')}';
    } catch (_) {
      return dateStr;
    }
  }
}

class _PendingResourceCard extends StatelessWidget {
  final Map<String, dynamic> resource;

  const _PendingResourceCard({required this.resource});

  @override
  Widget build(BuildContext context) {
    return Container(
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
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.amber.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  'PENDING REVIEW',
                  style: TextStyle(
                    color: Colors.amber[700],
                    fontWeight: FontWeight.w700,
                    fontSize: 11,
                  ),
                ),
              ),
              const Spacer(),
              Text(
                _formatDate(resource['created_at'] as String),
                style: Theme.of(context).textTheme.bodySmall
                    ?.copyWith(color: AppColors.textMuted),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            resource['title'] as String,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            resource['description'] as String? ?? 'No description',
            style: Theme.of(context).textTheme.bodyMedium
                ?.copyWith(color: AppColors.textSecondary),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _ResourceTag(label: resource['type'] as String? ?? 'Unknown'),
              if (resource['subject_id'] != null)
                _ResourceTag(label: 'Subject ID: ${resource['subject_id']}'),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              CircleAvatar(
                radius: 14,
                backgroundColor: AppColors.primary.withValues(alpha: 0.1),
                backgroundImage: resource['uploader']?['avatar_url'] != null
                    ? NetworkImage(resource['uploader']['avatar_url'] as String)
                    : null,
                child: resource['uploader']?['avatar_url'] == null
                    ? Text(
                        (resource['uploader']?['full_name'] as String? ??
                                'U')[0]
                            .toUpperCase(),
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
                  'Uploaded by ${resource['uploader']?['full_name'] as String? ?? resource['uploader']?['username'] as String? ?? 'Unknown'}',
                  style: Theme.of(context).textTheme.bodySmall
                      ?.copyWith(color: AppColors.textMuted),
                ),
              ),
              TextButton(
                onPressed: () => _approveResource(context),
                style: TextButton.styleFrom(foregroundColor: Colors.green[700]),
                child: const Text('Approve'),
              ),
              TextButton(
                onPressed: () => _rejectResource(context),
                style: TextButton.styleFrom(foregroundColor: Colors.red[700]),
                child: const Text('Reject'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _approveResource(BuildContext context) async {
    try {
      await SupabaseService.instance.db
          .from('resources')
          .update({
            'status': 'approved',
            'reviewed_by': AuthService.instance.currentUser!.id,
            'reviewed_at': DateTime.now().toIso8601String(),
          })
          .eq('id', resource['id'] as String);

      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('Resource approved'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      debugPrint('Error approving resource: $e');
    }
  }

  void _rejectResource(BuildContext context) async {
    try {
      await SupabaseService.instance.db
          .from('resources')
          .update({
            'status': 'rejected',
            'reviewed_by': AuthService.instance.currentUser!.id,
            'reviewed_at': DateTime.now().toIso8601String(),
          })
          .eq('id', resource['id'] as String);

      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('Resource rejected'),
            backgroundColor: Colors.orange,
          ),
        );
      }
    } catch (e) {
      debugPrint('Error rejecting resource: $e');
    }
  }

  String _formatDate(String dateStr) {
    try {
      final date = DateTime.parse(dateStr);
      return '${date.day}/${date.month}/${date.year} ${date.hour}:${date.minute.toString().padLeft(2, '0')}';
    } catch (_) {
      return dateStr;
    }
  }
}

class _ResourceTag extends StatelessWidget {
  final String label;

  const _ResourceTag({required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.primary.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: AppColors.primary.withValues(alpha: 0.3)),
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelSmall
            ?.copyWith(color: AppColors.primary, fontWeight: FontWeight.w600),
      ),
    );
  }
}

class _AdminActionCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _AdminActionCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: AppColors.surfaceMuted,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.border),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: AppColors.primary, size: 24),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: Theme.of(context).textTheme.bodyMedium
                          ?.copyWith(color: AppColors.textSecondary),
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.arrow_forward_ios_rounded,
                color: AppColors.textMuted,
                size: 16,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
