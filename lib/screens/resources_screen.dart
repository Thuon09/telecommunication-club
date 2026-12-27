import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/academic.dart';
import '../models/resource.dart';
import '../services/academic_service.dart';
import '../services/resource_service.dart';
import '../services/auth_service.dart';
import '../theme.dart';
import '../utils/navigation.dart';
import '../widgets/buttons.dart';
import '../widgets/resource_upload_dialog.dart';
import '../widgets/site_scaffold.dart';
import '../widgets/responsive.dart';

class ResourcesScreen extends StatefulWidget {
  const ResourcesScreen({super.key});

  @override
  State<ResourcesScreen> createState() => _ResourcesScreenState();
}

class _ResourcesScreenState extends State<ResourcesScreen> {
  final _searchController = TextEditingController();
  ResourceType? _selectedType;
  String? _selectedSubjectId;
  bool _showOnlyApproved = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final academicService = context.read<AcademicService>();
      if (academicService.catalogue.isEmpty && !academicService.isLoading) {
        academicService.loadCatalogue();
      }
      _loadResources();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadResources() async {
    final resourceService = context.read<ResourceService>();
    await resourceService.loadResources(
      searchQuery: _searchController.text.isEmpty
          ? null
          : _searchController.text,
      type: _selectedType,
      subjectId: _selectedSubjectId,
      approvedOnly: _showOnlyApproved,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Consumer3<AcademicService, ResourceService, AuthService>(
      builder: (context, academicService, resourceService, authService, _) {
        return SiteScaffold(
          currentPath: '/resources',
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
                    const SizedBox(height: 8),
                    Text(
                      'Find study materials, lecture notes, code examples, and more',
                      style: Theme.of(context).textTheme.bodyLarge
                          ?.copyWith(color: AppColors.textSecondary),
                    ),
                    const SizedBox(height: 32),

                    // Search & Filters
                    _buildSearchAndFilters(
                      context,
                      authService,
                      academicService.catalogue,
                    ),
                    const SizedBox(height: 24),

                    // Resources grid
                    _buildResourcesGrid(context, resourceService, authService),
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
    final canUpload = authService.isEngineer || authService.isAdmin;
    final titleStyle = Theme.of(context).textTheme.displayMedium?.copyWith(
      fontWeight: FontWeight.w800,
      color: AppColors.textPrimary,
    );
    final uploadButton = GradientButton(
      label: 'Upload Resource',
      icon: Icons.upload_rounded,
      onPressed: () => showResourceUploadDialog(
        context,
        contextLabel: 'the resource library',
      ),
    );

    Widget titleRow({required bool expandTitle}) {
      final title = Text('Resource Library', style: titleStyle);
      return Row(
        children: [
          Icon(
            Icons.insert_drive_file_rounded,
            size: 32,
            color: AppColors.primary,
          ),
          const SizedBox(width: 12),
          if (expandTitle) Expanded(child: title) else Flexible(child: title),
        ],
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        if (!canUpload) return titleRow(expandTitle: false);
        if (constraints.maxWidth < 640) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              titleRow(expandTitle: true),
              const SizedBox(height: 16),
              uploadButton,
            ],
          );
        }
        return Row(
          children: [
            Expanded(child: titleRow(expandTitle: true)),
            const SizedBox(width: 16),
            uploadButton,
          ],
        );
      },
    );
  }

  Widget _buildSearchAndFilters(
    BuildContext context,
    AuthService authService,
    List<SubjectListing> subjects,
  ) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isMobile = constraints.maxWidth < 768;

        if (isMobile) {
          return Column(
            children: [
              _buildSearchField(context),
              const SizedBox(height: 16),
              _buildFiltersRow(context, authService, subjects),
            ],
          );
        }

        return Row(
          children: [
            Expanded(flex: 3, child: _buildSearchField(context)),
            const SizedBox(width: 24),
            Expanded(
              flex: 2,
              child: _buildFiltersRow(context, authService, subjects),
            ),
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
        controller: _searchController,
        decoration: InputDecoration(
          hintText: 'Search resources...',
          prefixIcon: Icon(Icons.search_rounded, color: AppColors.textMuted),
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(vertical: 16),
        ),
        onSubmitted: (_) => _loadResources(),
      ),
    );
  }

  Widget _buildFiltersRow(
    BuildContext context,
    AuthService authService,
    List<SubjectListing> subjects,
  ) {
    final validSubjectId =
        _selectedSubjectId != null &&
            subjects.any((listing) => listing.subject.id == _selectedSubjectId)
        ? _selectedSubjectId
        : null;
    return Row(
      children: [
        Expanded(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.border),
              boxShadow: AppTheme.cardShadow,
            ),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<ResourceType?>(
                value: _selectedType,
                hint: Text(
                  'All Types',
                  style: Theme.of(context).textTheme.bodyMedium
                      ?.copyWith(color: AppColors.textSecondary),
                ),
                isExpanded: true,
                icon: Icon(
                  Icons.keyboard_arrow_down_rounded,
                  color: AppColors.textMuted,
                ),
                items: [
                  const DropdownMenuItem<ResourceType?>(
                    value: null,
                    child: Text('All Types'),
                  ),
                  ...ResourceType.values.map(
                    (type) => DropdownMenuItem<ResourceType?>(
                      value: type,
                      child: Row(
                        children: [
                          Icon(type.icon, size: 18, color: AppColors.primary),
                          const SizedBox(width: 8),
                          Text(type.displayName),
                        ],
                      ),
                    ),
                  ),
                ],
                onChanged: (value) {
                  setState(() => _selectedType = value);
                  _loadResources();
                },
              ),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.border),
              boxShadow: AppTheme.cardShadow,
            ),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<String?>(
                value: validSubjectId,
                hint: Text(
                  'All Subjects',
                  style: Theme.of(context).textTheme.bodyMedium
                      ?.copyWith(color: AppColors.textSecondary),
                ),
                isExpanded: true,
                icon: Icon(
                  Icons.keyboard_arrow_down_rounded,
                  color: AppColors.textMuted,
                ),
                items: [
                  const DropdownMenuItem<String?>(
                    value: null,
                    child: Text('All Subjects'),
                  ),
                  for (final listing in subjects)
                    DropdownMenuItem<String?>(
                      value: listing.subject.id,
                      child: Text(
                        listing.subject.code?.isNotEmpty == true
                            ? '${listing.subject.code} · ${listing.subject.title}'
                            : listing.subject.title,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                ],
                onChanged: (value) {
                  setState(() => _selectedSubjectId = value);
                  _loadResources();
                },
              ),
            ),
          ),
        ),
        const SizedBox(width: 12),
        if (authService.isAdmin)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.border),
              boxShadow: AppTheme.cardShadow,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Checkbox(
                  value: _showOnlyApproved,
                  onChanged: (value) {
                    setState(() => _showOnlyApproved = value ?? true);
                    _loadResources();
                  },
                  activeColor: AppColors.primary,
                ),
                Text(
                  'Approved only',
                  style: Theme.of(context).textTheme.bodyMedium
                      ?.copyWith(color: AppColors.textSecondary),
                ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _buildResourcesGrid(
    BuildContext context,
    ResourceService resourceService,
    AuthService authService,
  ) {
    if (resourceService.isLoading && resourceService.resources.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(64),
          child: CircularProgressIndicator(),
        ),
      );
    }

    if (resourceService.resources.isEmpty) {
      return _buildEmptyState(context, authService);
    }

    Future<void> open(Resource resource) async {
      final opened = await resourceService.openResource(resource.id);
      if (!opened && mounted) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            errorSnackBar(
              'Could not open "${resource.title}". Check that the file exists in the resources storage bucket.',
            ),
          );
      }
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final isMobile = constraints.maxWidth < 768;

        if (isMobile) {
          return ListView.separated(
            shrinkWrap: true,
            physics: const ClampingScrollPhysics(),
            itemCount: resourceService.resources.length,
            separatorBuilder: (_, _) => const SizedBox(height: 12),
            itemBuilder: (context, index) {
              final resource = resourceService.resources[index];
              return _ResourceCard(
                resource: resource,
                onTap: () => open(resource),
              );
            },
          );
        }

        // Grid for desktop
        return GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: constraints.maxWidth > 1200 ? 3 : 2,
            childAspectRatio: 1.1,
            crossAxisSpacing: 20,
            mainAxisSpacing: 20,
          ),
          itemCount: resourceService.resources.length,
          itemBuilder: (context, index) {
            final resource = resourceService.resources[index];
            return _ResourceCard(
              resource: resource,
              onTap: () => open(resource),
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
            Icon(
              Icons.folder_open_outlined,
              size: 80,
              color: AppColors.textMuted,
            ),
            const SizedBox(height: 24),
            Text(
              'No resources found',
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                color: AppColors.textSecondary,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'Try adjusting your search or filters',
              style: Theme.of(context).textTheme.bodyLarge
                  ?.copyWith(color: AppColors.textMuted),
              textAlign: TextAlign.center,
            ),
            if (authService.isEngineer || authService.isAdmin) ...[
              const SizedBox(height: 24),
              GradientButton(
                label: 'Upload Resource',
                icon: Icons.upload_rounded,
                onPressed: () => showResourceUploadDialog(
                  context,
                  contextLabel: 'the resource library',
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _ResourceCard extends StatelessWidget {
  final Resource resource;
  final VoidCallback onTap;

  const _ResourceCard({required this.resource, required this.onTap});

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
              // Resource icon/type header
              Container(
                height: 120,
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.1),
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(16),
                  ),
                ),
                child: Center(
                  child: Icon(
                    resource.resourceType.icon,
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
                      // Type badge & status
                      Row(
                        children: [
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
                                  resource.resourceType.icon,
                                  size: 12,
                                  color: AppColors.primary,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  resource.resourceType.displayName,
                                  style: Theme.of(context).textTheme.labelSmall
                                      ?.copyWith(
                                        color: AppColors.primary,
                                        fontWeight: FontWeight.w700,
                                      ),
                                ),
                              ],
                            ),
                          ),
                          const Spacer(),
                          _StatusBadge(status: resource.status),
                        ],
                      ),
                      const SizedBox(height: 12),

                      // Title
                      Text(
                        resource.title,
                        style: Theme.of(context).textTheme.titleMedium
                            ?.copyWith(
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary,
                            ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 8),

                      // Description
                      Text(
                        resource.description.isEmpty
                            ? 'No description'
                            : resource.description,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: AppColors.textSecondary,
                          height: 1.5,
                        ),
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                      ),

                      const Spacer(),

                      // Meta info
                      Row(
                        children: [
                          if (resource.fileSize != null) ...[
                            Icon(
                              Icons.insert_drive_file_outlined,
                              size: 12,
                              color: AppColors.textMuted,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              resource.formattedFileSize,
                              style: Theme.of(context).textTheme.labelSmall
                                  ?.copyWith(color: AppColors.textMuted),
                            ),
                            const SizedBox(width: 16),
                          ],
                          Icon(
                            Icons.download_outlined,
                            size: 12,
                            color: AppColors.textMuted,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            '${resource.downloadCount} '
                            '${resource.downloadCount == 1 ? 'download' : 'downloads'}',
                            style: Theme.of(context).textTheme.labelSmall
                                ?.copyWith(color: AppColors.textMuted),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),

                      // Uploader
                      Row(
                        children: [
                          CircleAvatar(
                            radius: 10,
                            backgroundColor: AppColors.primary.withValues(
                              alpha: 0.1,
                            ),
                            child: Text(
                              resource.uploaderName?.isNotEmpty == true
                                  ? resource.uploaderName![0].toUpperCase()
                                  : '?',
                              style: TextStyle(
                                color: AppColors.primary,
                                fontWeight: FontWeight.w700,
                                fontSize: 8,
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              'by ${resource.uploaderName ?? 'Unknown'}',
                              style: Theme.of(context).textTheme.labelSmall
                                  ?.copyWith(color: AppColors.textMuted),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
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
}

class _StatusBadge extends StatelessWidget {
  final String? status;

  const _StatusBadge({required this.status});

  @override
  Widget build(BuildContext context) {
    Color color;
    String label;

    switch (status) {
      case 'approved':
        color = Colors.green;
        label = 'Approved';
        break;
      case 'pending':
        color = Colors.orange;
        label = 'Pending';
        break;
      case 'rejected':
        color = Colors.red;
        label = 'Rejected';
        break;
      default:
        color = AppColors.textMuted;
        final raw = status?.trim() ?? '';
        if (raw.isEmpty) {
          label = 'Unknown';
        } else {
          final spaced = raw.replaceAll('_', ' ');
          label = spaced[0].toUpperCase() + spaced.substring(1);
        }
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelSmall
            ?.copyWith(color: color, fontWeight: FontWeight.w700),
      ),
    );
  }
}
