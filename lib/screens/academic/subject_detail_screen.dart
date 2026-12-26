import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../models/academic.dart';
import '../../../models/resource.dart';
import '../../../services/academic_service.dart';
import '../../../services/auth_service.dart';
import '../../../services/resource_service.dart';
import '../../../theme.dart';
import '../../../utils/navigation.dart';
import '../../../widgets/curriculum_editor_dialogs.dart';
import '../../../widgets/resource_upload_dialog.dart';
import '../../../widgets/site_scaffold.dart';
import '../../../widgets/responsive.dart';
import '../../../widgets/section_heading.dart';

class SubjectDetailScreen extends StatefulWidget {
  final String subjectId;

  const SubjectDetailScreen({super.key, required this.subjectId});

  @override
  State<SubjectDetailScreen> createState() => _SubjectDetailScreenState();
}

class _SubjectDetailScreenState extends State<SubjectDetailScreen> {
  Subject? _subject;
  Map<String, dynamic>? _hierarchy;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadData();
    });
  }

  Future<void> _loadData() async {
    final academicService = context.read<AcademicService>();
    final resourceService = context.read<ResourceService>();

    await Future.wait([
      academicService.loadChapters(widget.subjectId),
      resourceService.loadResourcesForSubject(widget.subjectId),
    ]);

    _hierarchy = await academicService.getSubjectHierarchy(widget.subjectId);
    _subject = _hierarchy?['subject'] as Subject?;

    if (mounted) setState(() {});
  }

  void _showSnack(SnackBar snack) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(snack);
  }

  Future<void> _addChapter() async {
    final created = await showChapterEditorDialog(
      context,
      subjectId: widget.subjectId,
    );
    if (created == null || !mounted) return;
    _showSnack(successSnackBar('Chapter "${created.title}" created.'));
    await _loadData();
  }

  Future<void> _editChapter(Chapter chapter) async {
    final updated = await showChapterEditorDialog(
      context,
      subjectId: widget.subjectId,
      chapter: chapter,
    );
    if (updated == null || !mounted) return;
    _showSnack(successSnackBar('Chapter "${updated.title}" updated.'));
    await _loadData();
  }

  Future<void> _deleteChapter(Chapter chapter) async {
    final confirmed = await showDeleteConfirmDialog(
      context,
      title: 'Delete Chapter',
      message:
          'Delete "${chapter.title}"? All lessons, attached resources and files inside this chapter will also be removed. This cannot be undone.',
    );
    if (!confirmed || !mounted) return;

    final academicService = context.read<AcademicService>();
    final ok = await academicService.deleteChapter(chapter.id);
    if (!mounted) return;
    if (ok) {
      _showSnack(successSnackBar('Chapter "${chapter.title}" deleted.'));
      await _loadData();
    } else {
      _showSnack(
        errorSnackBar(
          academicService.errorMessage ?? 'Failed to delete chapter.',
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthService>();
    final canUpload = auth.currentUser?.canUploadResources ?? false;

    return Consumer2<AcademicService, ResourceService>(
      builder: (context, academicService, resourceService, _) {
        return SiteScaffold(
          currentPath: '/subject/${widget.subjectId}',
          hero: _buildHero(context),
          sections: [
            Section(
              top: 40,
              bottom: 80,
              child: ContentWidth(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Subject header info
                    _buildSubjectHeader(context),
                    const SizedBox(height: 32),

                    // Learning objectives
                    if (_subject?.learningObjectives.isNotEmpty ?? false) ...[
                      SectionHeading(
                        eyebrow: _subject?.title ?? 'Subject',
                        title: 'Learning Objectives',
                        subtitle: 'What you will learn in this subject',
                      ),
                      const SizedBox(height: 16),
                      _buildLearningObjectives(context),
                      const SizedBox(height: 32),
                    ],

                    // Chapters
                    LayoutBuilder(
                      builder: (context, constraints) {
                        const heading = SectionHeading(
                          eyebrow: 'Chapters',
                          title: 'Chapters & Lessons',
                          subtitle: 'Navigate through the structured content',
                        );
                        final addButton = FilledButton.icon(
                          onPressed: _addChapter,
                          icon: const Icon(Icons.add_rounded, size: 18),
                          label: const Text('Add Chapter'),
                        );
                        if (constraints.maxWidth < 700) {
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              heading,
                              if (canUpload) ...[
                                const SizedBox(height: 12),
                                addButton,
                              ],
                            ],
                          );
                        }
                        return Row(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            const Expanded(child: heading),
                            if (canUpload) ...[
                              const SizedBox(width: 16),
                              addButton,
                            ],
                          ],
                        );
                      },
                    ),
                    const SizedBox(height: 16),
                    _buildChapters(context, academicService.chapters, canUpload),

                    const SizedBox(height: 32),

                    // Resources
                    if (resourceService.resources.isNotEmpty || canUpload) ...[
                      LayoutBuilder(
                        builder: (context, constraints) {
                          const heading = SectionHeading(
                            eyebrow: 'Resources',
                            title: 'Learning Resources',
                            subtitle:
                                'Slides, PDFs and supplementary materials for this subject',
                          );
                          final uploadButton = FilledButton.icon(
                            onPressed: () => showResourceUploadDialog(
                              context,
                              subjectId: widget.subjectId,
                              contextLabel: _subject?.title,
                            ),
                            icon: const Icon(
                              Icons.upload_file_rounded,
                              size: 18,
                            ),
                            label: const Text('Upload slides / PDF'),
                          );
                          if (constraints.maxWidth < 700) {
                            return Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                heading,
                                if (canUpload) ...[
                                  const SizedBox(height: 12),
                                  uploadButton,
                                ],
                              ],
                            );
                          }
                          return Row(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              const Expanded(child: heading),
                              if (canUpload) ...[
                                const SizedBox(width: 16),
                                uploadButton,
                              ],
                            ],
                          );
                        },
                      ),
                      const SizedBox(height: 16),
                      if (resourceService.resources.isNotEmpty)
                        _buildResources(context, resourceService.resources)
                      else
                        _buildEmptyResources(context, canUpload),
                    ],
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildHero(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(gradient: AppTheme.heroGradient),
      child: Padding(
        padding: EdgeInsets.only(
          top: MediaQuery.of(context).padding.top + 100,
          bottom: 80,
          left: 24,
          right: 24,
        ),
        child: ContentWidth(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (_subject?.code != null) ...[
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    _subject!.code!,
                    style: Theme.of(context).textTheme.labelLarge?.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.5,
                    ),
                  ),
                ),
                const SizedBox(height: 16),
              ],
              Text(
                _subject?.title ?? 'Subject Details',
                style: Theme.of(context).textTheme.displaySmall?.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                _subject?.description ?? 'Explore chapters, lessons, and resources for this subject.',
                style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                  color: Colors.white.withValues(alpha: 0.9),
                  height: 1.6,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSubjectHeader(BuildContext context) {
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
          Row(
            children: [
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  gradient: AppTheme.brandGradient,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.primary.withValues(alpha: 0.25),
                      blurRadius: 16,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: _subject?.icon != null
                    ? Icon(
                        _getIconFromString(_subject!.icon!),
                        color: Colors.white,
                        size: 32,
                      )
                    : Icon(
                        Icons.school_outlined,
                        color: Colors.white,
                        size: 32,
                      ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (_subject?.code != null) ...[
                      Text(
                        _subject!.code!,
                        style: Theme.of(context).textTheme.labelLarge?.copyWith(
                          color: AppColors.primary,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.5,
                        ),
                      ),
                      const SizedBox(height: 4),
                    ],
                    Text(
                      _subject?.title ?? 'Subject',
                      style: Theme.of(context).textTheme.headlineSmall
                          ?.copyWith(
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                          ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            _subject?.description ?? '',
            style: Theme.of(context).textTheme.bodyLarge
                ?.copyWith(color: AppColors.textSecondary, height: 1.6),
          ),
          if (_subject?.professorName?.trim().isNotEmpty ?? false) ...[
            const SizedBox(height: 16),
            Row(
              children: [
                Icon(
                  Icons.person_outline_rounded,
                  size: 20,
                  color: AppColors.primary,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Professor: ${_subject!.professorName!.trim()}',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: AppColors.textPrimary,
                      fontWeight: FontWeight.w600,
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

  Widget _buildLearningObjectives(BuildContext context) {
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
        children: _subject!.learningObjectives.map((objective) {
          return Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  margin: const EdgeInsets.only(top: 6),
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: AppColors.primary,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    objective,
                    style: Theme.of(context).textTheme.bodyLarge
                        ?.copyWith(color: AppColors.textSecondary, height: 1.6),
                  ),
                ),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildChapters(
    BuildContext context,
    List<Chapter> chapters,
    bool canUpload,
  ) {
    if (chapters.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(32),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppColors.border),
          boxShadow: AppTheme.cardShadow,
        ),
        child: Center(
          child: Column(
            children: [
              Icon(
                Icons.menu_book_outlined,
                size: 48,
                color: AppColors.textMuted,
              ),
              const SizedBox(height: 16),
              Text(
                'No chapters yet',
                style: Theme.of(context).textTheme.titleMedium
                    ?.copyWith(color: AppColors.textSecondary),
              ),
              const SizedBox(height: 8),
              Text(
                canUpload
                    ? 'Create the first chapter to start adding lessons to this subject.'
                    : 'Chapters will be added by engineers and administrators.',
                style: Theme.of(context).textTheme.bodyMedium
                    ?.copyWith(color: AppColors.textMuted),
                textAlign: TextAlign.center,
              ),
              if (canUpload) ...[
                const SizedBox(height: 16),
                FilledButton.icon(
                  onPressed: _addChapter,
                  icon: const Icon(Icons.add_rounded, size: 18),
                  label: const Text('Add Chapter'),
                ),
              ],
            ],
          ),
        ),
      );
    }

    return ListView.separated(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: chapters.length,
      separatorBuilder: (_, _) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        final chapter = chapters[index];
        return _ChapterCard(
          chapter: chapter,
          canManage: canUpload,
          onEdit: () => _editChapter(chapter),
          onDelete: () => _deleteChapter(chapter),
        );
      },
    );
  }

  Widget _buildEmptyResources(BuildContext context, bool canUpload) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.folder_open_rounded,
            color: AppColors.textMuted,
            size: 26,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              canUpload
                  ? 'No resources yet. Upload a PDF or PPTX to share lecture slides with students.'
                  : 'No resources have been uploaded for this subject yet.',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildResources(BuildContext context, List<Resource> resources) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isMobile = constraints.maxWidth < 768;
        final crossAxisCount = isMobile ? 1 : 2;
        final childAspectRatio = isMobile ? 4.0 : 3.5;

        return GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: crossAxisCount,
            childAspectRatio: childAspectRatio,
            crossAxisSpacing: 16,
            mainAxisSpacing: 16,
          ),
          itemCount: resources.length,
          itemBuilder: (context, index) {
            final resource = resources[index];
            return _ResourceCard(resource: resource);
          },
        );
      },
    );
  }

  IconData _getIconFromString(String iconName) {
    switch (iconName) {
      case 'wifi':
        return Icons.wifi;
      case 'router':
        return Icons.router;
      case 'satellite':
        return Icons.satellite;
      case 'cable':
        return Icons.cable;
      case 'code':
        return Icons.code;
      case 'science':
        return Icons.science;
      case 'functions':
        return Icons.functions;
      case 'developer_board':
        return Icons.developer_board;
      case 'engineering':
        return Icons.engineering;
      case 'work':
        return Icons.work;
      default:
        return Icons.school_outlined;
    }
  }
}

class _ChapterCard extends StatelessWidget {
  final Chapter chapter;
  final bool canManage;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;

  const _ChapterCard({
    required this.chapter,
    this.canManage = false,
    this.onEdit,
    this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: () => Navigator.of(context).pushNamed('/chapter/${chapter.id}'),
        child: Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.border),
            boxShadow: AppTheme.softShadow,
          ),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  gradient: AppTheme.brandGradient,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Center(
                  child: Text(
                    '${chapter.chapterNumber}',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      chapter.title,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    if (chapter.description.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        chapter.description,
                        style: Theme.of(context).textTheme.bodyMedium
                            ?.copyWith(color: AppColors.textSecondary),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ],
                ),
              ),
              if (canManage)
                PopupMenuButton<String>(
                  tooltip: 'Chapter actions',
                  icon: const Icon(
                    Icons.more_vert_rounded,
                    color: AppColors.textMuted,
                  ),
                  onSelected: (value) {
                    if (value == 'edit') onEdit?.call();
                    if (value == 'delete') onDelete?.call();
                  },
                  itemBuilder: (context) => const [
                    PopupMenuItem(
                      value: 'edit',
                      child: ListTile(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        leading: Icon(Icons.edit_outlined, size: 18),
                        title: Text('Edit chapter'),
                      ),
                    ),
                    PopupMenuItem(
                      value: 'delete',
                      child: ListTile(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        leading: Icon(
                          Icons.delete_outline_rounded,
                          size: 18,
                          color: AppColors.danger,
                        ),
                        title: Text(
                          'Delete chapter',
                          style: TextStyle(color: AppColors.danger),
                        ),
                      ),
                    ),
                  ],
                ),
              const SizedBox(width: 4),
              Icon(
                Icons.arrow_forward_ios_rounded,
                color: AppColors.textMuted,
                size: 18,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

IconData _getIconData(String iconName) {
  switch (iconName) {
    case 'picture_as_pdf':
      return Icons.picture_as_pdf;
    case 'description':
      return Icons.description;
    case 'slideshow':
      return Icons.slideshow;
    case 'image':
      return Icons.image;
    case 'video_library':
      return Icons.video_library;
    case 'assignment':
      return Icons.assignment;
    case 'check_circle':
      return Icons.check_circle;
    case 'code':
      return Icons.code;
    case 'folder':
      return Icons.folder;
    default:
      return Icons.insert_drive_file;
  }
}

class _ResourceCard extends StatelessWidget {
  final Resource resource;

  const _ResourceCard({required this.resource});

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: () async {
          final opened = await ResourceService.instance.openResource(
            resource.id,
          );
          if (!opened && context.mounted) {
            ScaffoldMessenger.of(context)
              ..hideCurrentSnackBar()
              ..showSnackBar(
                errorSnackBar(
                  'Could not open "${resource.title}". Check that the file exists in the resources storage bucket.',
                ),
              );
          }
        },
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.border),
            boxShadow: AppTheme.softShadow,
          ),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  _getIconData(resource.resourceType.iconName),
                  color: AppColors.primary,
                  size: 24,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      resource.title,
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.surfaceMuted,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            resource.resourceType.displayName,
                            style: Theme.of(context).textTheme.labelSmall
                                ?.copyWith(
                                  color: AppColors.textSecondary,
                                  fontWeight: FontWeight.w600,
                                ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        if (resource.fileSize != null)
                          Text(
                            resource.formattedFileSize,
                            style: Theme.of(context).textTheme.labelSmall
                                ?.copyWith(color: AppColors.textMuted),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              Icon(Icons.download_rounded, color: AppColors.primary, size: 20),
            ],
          ),
        ),
      ),
    );
  }
}
