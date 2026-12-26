import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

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

class ChapterLessonScreen extends StatefulWidget {
  final String chapterId;

  const ChapterLessonScreen({super.key, required this.chapterId});

  @override
  State<ChapterLessonScreen> createState() => _ChapterLessonScreenState();
}

class _ChapterLessonScreenState extends State<ChapterLessonScreen> {
  Chapter? _chapter;
  Subject? _subject;
  Lesson? _selectedLesson;
  final Map<String, List<Resource>> _lessonResources = {};
  final Set<String> _loadingLessonResourceIds = {};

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
      academicService.loadLessons(widget.chapterId),
      resourceService.loadResourcesForChapter(widget.chapterId),
    ]);

    _chapter = await academicService.getChapter(widget.chapterId);
    if (_chapter != null) {
      _subject = await academicService.getSubject(_chapter!.subjectId);
    }

    if (academicService.lessons.isNotEmpty) {
      _selectedLesson = academicService.lessons.first;
    }

    if (mounted) setState(() {});

    final firstLesson = _selectedLesson;
    if (firstLesson != null) {
      await _loadLessonResources(firstLesson.id);
    }
  }

  Future<void> _loadLessonResources(
    String lessonId, {
    bool force = false,
  }) async {
    if (!force && _lessonResources.containsKey(lessonId)) return;
    if (_loadingLessonResourceIds.contains(lessonId)) return;

    if (mounted) {
      setState(() => _loadingLessonResourceIds.add(lessonId));
    } else {
      _loadingLessonResourceIds.add(lessonId);
    }

    try {
      final resources = await context
          .read<ResourceService>()
          .fetchResourcesForLesson(lessonId);
      if (!mounted) return;
      setState(() {
        _lessonResources[lessonId] = resources;
      });
    } catch (e) {
      debugPrint('Error loading lesson resources: $e');
    } finally {
      if (mounted) {
        setState(() => _loadingLessonResourceIds.remove(lessonId));
      } else {
        _loadingLessonResourceIds.remove(lessonId);
      }
    }
  }

  void _selectLesson(Lesson lesson) {
    setState(() => _selectedLesson = lesson);
    _loadLessonResources(lesson.id);
  }

  void _showSnack(SnackBar snack) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(snack);
  }

  Future<void> _reloadLessons({String? selectLessonId}) async {
    final academicService = context.read<AcademicService>();
    await academicService.loadLessons(widget.chapterId);
    if (!mounted) return;

    final lessons = academicService.lessons;
    Lesson? selected;
    if (selectLessonId != null) {
      for (final lesson in lessons) {
        if (lesson.id == selectLessonId) {
          selected = lesson;
          break;
        }
      }
    }
    if (selected == null && lessons.isNotEmpty) {
      selected = lessons.first;
    }

    setState(() => _selectedLesson = selected);
    if (selected != null) {
      await _loadLessonResources(selected.id, force: true);
    }
  }

  Future<void> _addLesson() async {
    final created = await showLessonEditorDialog(
      context,
      chapterId: widget.chapterId,
    );
    if (created == null || !mounted) return;
    _showSnack(successSnackBar('Lesson "${created.title}" created.'));
    await _reloadLessons(selectLessonId: created.id);
  }

  Future<void> _editLesson(Lesson lesson) async {
    final updated = await showLessonEditorDialog(
      context,
      chapterId: widget.chapterId,
      lesson: lesson,
    );
    if (updated == null || !mounted) return;
    _showSnack(successSnackBar('Lesson "${updated.title}" updated.'));
    await _reloadLessons(selectLessonId: updated.id);
  }

  Future<void> _deleteLesson(Lesson lesson) async {
    final confirmed = await showDeleteConfirmDialog(
      context,
      title: 'Delete Lesson',
      message:
          'Delete "${lesson.title}"? Files attached to this lesson and student progress for it will also be removed. This cannot be undone.',
    );
    if (!confirmed || !mounted) return;

    final academicService = context.read<AcademicService>();
    final ok = await academicService.deleteLesson(lesson.id);
    if (!mounted) return;
    if (!ok) {
      _showSnack(
        errorSnackBar(
          academicService.errorMessage ?? 'Failed to delete lesson.',
        ),
      );
      return;
    }

    _lessonResources.remove(lesson.id);
    _showSnack(successSnackBar('Lesson "${lesson.title}" deleted.'));
    final keepId = _selectedLesson?.id == lesson.id
        ? null
        : _selectedLesson?.id;
    await _reloadLessons(selectLessonId: keepId);
  }

  Future<void> _editChapter() async {
    final chapter = _chapter;
    if (chapter == null) return;
    final updated = await showChapterEditorDialog(
      context,
      subjectId: chapter.subjectId,
      chapter: chapter,
    );
    if (updated == null || !mounted) return;

    final fresh = await context.read<AcademicService>().getChapter(
      widget.chapterId,
    );
    if (!mounted) return;
    setState(() => _chapter = fresh ?? updated);
    _showSnack(successSnackBar('Chapter "${updated.title}" updated.'));
  }

  Future<void> _openUploadDialog(
    BuildContext context, {
    String? lessonId,
    String? contextLabel,
  }) async {
    final resourceService = context.read<ResourceService>();
    await showResourceUploadDialog(
      context,
      subjectId: _chapter?.subjectId,
      chapterId: widget.chapterId,
      lessonId: lessonId,
      contextLabel: contextLabel ?? _chapter?.title,
    );
    if (!mounted) return;

    await resourceService.loadResourcesForChapter(widget.chapterId);
    if (lessonId != null) {
      await _loadLessonResources(lessonId, force: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthService>();
    final canUpload = auth.currentUser?.canUploadResources ?? false;

    return Consumer2<AcademicService, ResourceService>(
      builder: (context, academicService, resourceService, _) {
        return SiteScaffold(
          currentPath: '/chapter/${widget.chapterId}',
          hero: _buildHero(context),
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
                        academicService,
                        resourceService,
                        canUpload,
                      );
                    }
                    return _buildDesktopLayout(
                      context,
                      academicService,
                      resourceService,
                      canUpload,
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

  Widget _buildHero(BuildContext context) {
    final canManage = context.watch<AuthService>().currentUser
        ?.canUploadResources ??
        false;
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(gradient: AppTheme.heroGradient),
      child: Padding(
        padding: EdgeInsets.only(
          top: MediaQuery.of(context).padding.top + 100,
          bottom: 60,
          left: 24,
          right: 24,
        ),
        child: ContentWidth(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  if (_subject?.code != null) ...[
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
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
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                  ],
                  Text(
                    'Chapter ${_chapter?.chapterNumber ?? ''}',
                    style: Theme.of(context).textTheme.labelLarge?.copyWith(
                      color: Colors.white.withValues(alpha: 0.8),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                _chapter?.title ?? 'Chapter Lessons',
                style: Theme.of(context).textTheme.displaySmall?.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w800,
                ),
              ),
              if (_chapter?.description.isNotEmpty ?? false) ...[
                const SizedBox(height: 12),
                Text(
                  _chapter!.description,
                  style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                    color: Colors.white.withValues(alpha: 0.9),
                    height: 1.6,
                  ),
                ),
              ],
              if (canManage && _chapter != null) ...[
                const SizedBox(height: 16),
                OutlinedButton.icon(
                  onPressed: _editChapter,
                  icon: const Icon(Icons.edit_outlined, size: 18),
                  label: const Text('Edit chapter'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.white,
                    side: BorderSide(
                      color: Colors.white.withValues(alpha: 0.6),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildLessonsHeading(
    BuildContext context, {
    required bool canUpload,
    required int lessonCount,
    bool showCount = false,
  }) {
    final heading = SectionHeading(
      eyebrow: _chapter?.title ?? 'Chapter',
      title: 'Lessons',
      subtitle: showCount
          ? '$lessonCount lesson${lessonCount == 1 ? '' : 's'}'
          : 'Tap a lesson to view content',
    );
    final addButton = FilledButton.icon(
      onPressed: _addLesson,
      icon: const Icon(Icons.add_rounded, size: 18),
      label: const Text('Add Lesson'),
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 520) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              heading,
              if (canUpload) ...[const SizedBox(height: 12), addButton],
            ],
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(child: heading),
            if (canUpload) ...[const SizedBox(width: 12), addButton],
          ],
        );
      },
    );
  }

  Widget _buildMobileLayout(
    BuildContext context,
    AcademicService academicService,
    ResourceService resourceService,
    bool canUpload,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Lesson list
        _buildLessonsHeading(
          context,
          canUpload: canUpload,
          lessonCount: academicService.lessons.length,
        ),
        const SizedBox(height: 16),
        _buildLessonList(context, academicService.lessons, canUpload),
        const SizedBox(height: 32),

        // Selected lesson content
        if (_selectedLesson != null) ...[
          _buildLessonContent(context, _selectedLesson!, canUpload),
          const SizedBox(height: 24),
        ],

        // Resources
        if (resourceService.resources.isNotEmpty || canUpload) ...[
          SectionHeading(
            eyebrow: _chapter?.title ?? 'Chapter',
            title: 'Resources',
            subtitle:
                'Slides, PDFs and supplementary materials for this chapter',
          ),
          if (canUpload) ...[
            const SizedBox(height: 12),
            _buildUploadButton(context),
          ],
          const SizedBox(height: 16),
          if (resourceService.resources.isNotEmpty)
            _buildResourcesList(context, resourceService.resources)
          else
            _buildEmptyResourcesNote(context, canUpload),
        ],
      ],
    );
  }

  Widget _buildDesktopLayout(
    BuildContext context,
    AcademicService academicService,
    ResourceService resourceService,
    bool canUpload,
  ) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Sidebar with lessons
        SizedBox(
          width: 320,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildLessonsHeading(
                context,
                canUpload: canUpload,
                lessonCount: academicService.lessons.length,
                showCount: true,
              ),
              const SizedBox(height: 16),
              _buildLessonList(context, academicService.lessons, canUpload),
              if (resourceService.resources.isNotEmpty || canUpload) ...[
                const SizedBox(height: 24),
                SectionHeading(
                  eyebrow: _chapter?.title ?? 'Chapter',
                  title: 'Resources',
                  subtitle: resourceService.resources.isEmpty
                      ? 'Slides, PDFs and materials'
                      : '${resourceService.resources.length} resources',
                ),
                if (canUpload) ...[
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: _buildUploadButton(context),
                  ),
                ],
                const SizedBox(height: 16),
                if (resourceService.resources.isNotEmpty)
                  _buildResourcesList(context, resourceService.resources)
                else
                  _buildEmptyResourcesNote(context, canUpload),
              ],
            ],
          ),
        ),
        const SizedBox(width: 32),
        // Main content area
        Expanded(
          child: _selectedLesson != null
              ? _buildLessonContent(context, _selectedLesson!, canUpload)
              : _buildEmptyLessonState(context),
        ),
      ],
    );
  }

  Widget _buildUploadButton(BuildContext context) {
    return OutlinedButton.icon(
      onPressed: () => _openUploadDialog(context),
      icon: const Icon(Icons.upload_file_rounded, size: 18),
      label: const Text('Upload file'),
    );
  }

  Widget _buildEmptyResourcesNote(BuildContext context, bool canUpload) {
    return Text(
      canUpload
          ? 'No resources yet. Upload a PDF or PPTX for this chapter.'
          : 'No resources have been uploaded for this chapter yet.',
      style: Theme.of(
        context,
      ).textTheme.bodySmall?.copyWith(color: AppColors.textMuted, height: 1.45),
    );
  }

  Widget _buildLessonList(
    BuildContext context,
    List<Lesson> lessons,
    bool canUpload,
  ) {
    if (lessons.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(32),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.border),
        ),
        child: Center(
          child: Column(
            children: [
              Icon(
                Icons.menu_book_rounded,
                size: 48,
                color: AppColors.textMuted,
              ),
              const SizedBox(height: 16),
              Text(
                'No lessons yet',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                canUpload
                    ? 'Add the first lesson to this chapter.'
                    : 'Lessons will appear here once added.',
                style: Theme.of(
                  context,
                ).textTheme.bodyMedium?.copyWith(color: AppColors.textMuted),
                textAlign: TextAlign.center,
              ),
              if (canUpload) ...[
                const SizedBox(height: 16),
                FilledButton.icon(
                  onPressed: _addLesson,
                  icon: const Icon(Icons.add_rounded, size: 18),
                  label: const Text('Add Lesson'),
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
      itemCount: lessons.length,
      separatorBuilder: (_, _) => const SizedBox(height: 8),
      itemBuilder: (context, index) {
        final lesson = lessons[index];
        final isSelected = _selectedLesson?.id == lesson.id;
        return _LessonListItem(
          lesson: lesson,
          isSelected: isSelected,
          onTap: () => _selectLesson(lesson),
          canManage: canUpload,
          onEdit: () => _editLesson(lesson),
          onDelete: () => _deleteLesson(lesson),
        );
      },
    );
  }

  Widget _buildLessonContent(
    BuildContext context,
    Lesson lesson,
    bool canUpload,
  ) {
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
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
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        gradient: AppTheme.brandGradient,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Center(
                        child: Text(
                          '${lesson.lessonNumber}',
                          style: Theme.of(context).textTheme.titleMedium
                              ?.copyWith(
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
                            'Lesson ${lesson.lessonNumber}',
                            style: Theme.of(context).textTheme.labelMedium
                                ?.copyWith(
                                  color: AppColors.primary,
                                  fontWeight: FontWeight.w700,
                                ),
                          ),
                          Text(
                            lesson.title,
                            style: Theme.of(context).textTheme.titleLarge
                                ?.copyWith(
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.textPrimary,
                                ),
                          ),
                        ],
                      ),
                    ),
                    if (canUpload) ...[
                      const SizedBox(width: 8),
                      IconButton(
                        onPressed: () => _editLesson(lesson),
                        icon: const Icon(Icons.edit_outlined, size: 20),
                        color: AppColors.primary,
                        tooltip: 'Edit lesson',
                      ),
                      IconButton(
                        onPressed: () => _deleteLesson(lesson),
                        icon: const Icon(Icons.delete_outline_rounded, size: 20),
                        color: AppColors.danger,
                        tooltip: 'Delete lesson',
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 24),
                Text(
                  lesson.content,
                  style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                    color: AppColors.textSecondary,
                    height: 1.7,
                  ),
                ),
                const SizedBox(height: 24),

                // Images
                if (lesson.images.isNotEmpty) ...[
                  SectionHeading(
                    eyebrow: _selectedLesson?.title ?? 'Lesson',
                    title: 'Diagrams & Images',
                  ),
                  const SizedBox(height: 16),
                  _buildImagesGrid(context, lesson.images),
                  const SizedBox(height: 24),
                ],

                // Equations
                if (lesson.equations.isNotEmpty) ...[
                  SectionHeading(
                    eyebrow: _selectedLesson?.title ?? 'Lesson',
                    title: 'Mathematical Equations',
                  ),
                  const SizedBox(height: 16),
                  _buildEquations(context, lesson.equations),
                  const SizedBox(height: 24),
                ],

                // Code examples
                if (lesson.codeExamples.isNotEmpty) ...[
                  SectionHeading(
                    eyebrow: _selectedLesson?.title ?? 'Lesson',
                    title: 'Code Examples',
                  ),
                  const SizedBox(height: 16),
                  _buildCodeExamples(context, lesson.codeExamples),
                  const SizedBox(height: 24),
                ],

                // Video URLs
                if (lesson.videoUrls.isNotEmpty) ...[
                  SectionHeading(
                    eyebrow: _selectedLesson?.title ?? 'Lesson',
                    title: 'Video Resources',
                  ),
                  const SizedBox(height: 16),
                  _buildVideoLinks(context, lesson.videoUrls),
                  const SizedBox(height: 24),
                ],

                // Practice exercises
                if (lesson.practiceExercises.isNotEmpty) ...[
                  SectionHeading(
                    eyebrow: _selectedLesson?.title ?? 'Lesson',
                    title: 'Practice Exercises',
                  ),
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.05),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: AppColors.primary.withValues(alpha: 0.2),
                      ),
                    ),
                    child: Text(
                      lesson.practiceExercises,
                      style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                        color: AppColors.textSecondary,
                        height: 1.7,
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                ],

                // References
                if (lesson.references.isNotEmpty) ...[
                  SectionHeading(
                    eyebrow: _selectedLesson?.title ?? 'Lesson',
                    title: 'References',
                  ),
                  const SizedBox(height: 16),
                  _buildReferences(context, lesson.references),
                ],

                // Files attached directly to this lesson
                if (canUpload ||
                    _lessonResources[lesson.id]?.isNotEmpty == true ||
                    _loadingLessonResourceIds.contains(lesson.id)) ...[
                  const SizedBox(height: 24),
                  _buildLessonResourcesSection(context, lesson, canUpload),
                ],
              ],
            ),
          ),
          const SizedBox(height: 24),

          // Navigation
          _buildLessonNavigation(context, lesson),
        ],
      ),
    );
  }

  Widget _buildLessonResourcesSection(
    BuildContext context,
    Lesson lesson,
    bool canUpload,
  ) {
    final resources = _lessonResources[lesson.id] ?? const <Resource>[];
    final isLoading = _loadingLessonResourceIds.contains(lesson.id);

    final heading = SectionHeading(
      eyebrow: 'Lesson ${lesson.lessonNumber}',
      title: 'Lesson Resources',
      subtitle: resources.isEmpty
          ? 'Files attached directly to this lesson'
          : '${resources.length} file${resources.length == 1 ? '' : 's'} for this lesson',
    );

    final uploadButton = FilledButton.icon(
      onPressed: () => _openUploadDialog(
        context,
        lessonId: lesson.id,
        contextLabel: lesson.title,
      ),
      icon: const Icon(Icons.upload_file_rounded, size: 18),
      label: const Text('Upload file'),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        LayoutBuilder(
          builder: (context, constraints) {
            if (constraints.maxWidth < 520) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  heading,
                  if (canUpload) ...[
                    const SizedBox(height: 12),
                    SizedBox(width: double.infinity, child: uploadButton),
                  ],
                ],
              );
            }
            return Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Expanded(child: heading),
                if (canUpload) ...[const SizedBox(width: 16), uploadButton],
              ],
            );
          },
        ),
        const SizedBox(height: 16),
        if (isLoading)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 16),
            child: Center(child: CircularProgressIndicator()),
          )
        else if (resources.isEmpty)
          Text(
            canUpload
                ? 'No files for this lesson yet. Upload a PDF, slides, or other file with the button above.'
                : 'No files have been uploaded for this lesson yet.',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: AppColors.textMuted,
              height: 1.45,
            ),
          )
        else
          _buildResourcesList(context, resources),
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
          itemCount: images.length,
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
                loadingBuilder: (context, child, loadingProgress) {
                  if (loadingProgress == null) return child;
                  return Container(
                    color: AppColors.surfaceMuted,
                    child: const Center(child: CircularProgressIndicator()),
                  );
                },
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildEquations(BuildContext context, List<String> equations) {
    return Column(
      children: equations.map((eq) {
        return Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.surfaceMuted,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.border),
          ),
          child: Row(
            children: [
              Icon(Icons.functions, color: AppColors.primary, size: 20),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  eq,
                  style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                    fontFamily: 'monospace',
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }

  Widget _buildCodeExamples(
    BuildContext context,
    List<Map<String, String>> examples,
  ) {
    return Column(
      children: examples.map((example) {
        final language = example['language'] ?? 'text';
        final code = example['code'] ?? '';
        return Container(
          margin: const EdgeInsets.only(bottom: 12),
          decoration: BoxDecoration(
            color: AppColors.navy,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: AppColors.navyDeep,
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(12),
                  ),
                ),
                child: Row(
                  children: [
                    Text(
                      language.toUpperCase(),
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: AppColors.accent,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 0.5,
                      ),
                    ),
                    const Spacer(),
                    IconButton(
                      icon: Icon(
                        Icons.copy_rounded,
                        color: AppColors.textMuted,
                        size: 18,
                      ),
                      onPressed: () async {
                        await Clipboard.setData(ClipboardData(text: code));
                        if (!context.mounted) return;
                        ScaffoldMessenger.of(context)
                          ..hideCurrentSnackBar()
                          ..showSnackBar(
                            successSnackBar('Code copied to clipboard'),
                          );
                      },
                      tooltip: 'Copy code',
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(16),
                child: SelectableText(
                  code,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    fontFamily: 'monospace',
                    color: Colors.white,
                    height: 1.6,
                  ),
                ),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }

  Widget _buildVideoLinks(BuildContext context, List<String> videoUrls) {
    return Column(
      children: videoUrls.map((url) {
        return Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.border),
            boxShadow: AppTheme.cardShadow,
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.red.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  Icons.play_circle_outline_rounded,
                  color: Colors.red[600],
                  size: 24,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Video Resource',
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    Text(
                      url,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: AppColors.textMuted,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              IconButton(
                icon: Icon(Icons.open_in_new_rounded, color: AppColors.primary),
                onPressed: () async {
                  final uri = Uri.tryParse(url);
                  final opened = uri != null &&
                      await launchUrl(
                        uri,
                        mode: LaunchMode.externalApplication,
                      );
                  if (!opened && context.mounted) {
                    ScaffoldMessenger.of(context)
                      ..hideCurrentSnackBar()
                      ..showSnackBar(
                        errorSnackBar('Could not open "$url"'),
                      );
                  }
                },
                tooltip: 'Open video',
              ),
            ],
          ),
        );
      }).toList(),
    );
  }

  Widget _buildReferences(BuildContext context, List<String> references) {
    return Column(
      children: references.map((ref) {
        return Container(
          margin: const EdgeInsets.only(bottom: 8),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: AppColors.border),
          ),
          child: Row(
            children: [
              Icon(Icons.book_outlined, color: AppColors.textMuted, size: 18),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  ref,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }

  Widget _buildLessonNavigation(BuildContext context, Lesson lesson) {
    final academicService = context.read<AcademicService>();
    final lessons = academicService.lessons;
    final currentIndex = lessons.indexWhere((l) => l.id == lesson.id);

    return Row(
      children: [
        // Previous lesson
        Expanded(
          child: OutlinedButton.icon(
            icon: const Icon(Icons.arrow_back_rounded),
            label: const Text('Previous'),
            onPressed: currentIndex > 0
                ? () => _selectLesson(lessons[currentIndex - 1])
                : null,
            style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 16),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
        ),
        const SizedBox(width: 16),
        // Next lesson
        Expanded(
          child: FilledButton.icon(
            icon: const Icon(Icons.arrow_forward_rounded),
            label: const Text('Next'),
            onPressed: currentIndex >= 0 && currentIndex < lessons.length - 1
                ? () => _selectLesson(lessons[currentIndex + 1])
                : null,
            style: FilledButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 16),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildEmptyLessonState(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(64),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
        boxShadow: AppTheme.cardShadow,
      ),
      child: Center(
        child: Column(
          children: [
            Icon(Icons.menu_book_rounded, size: 64, color: AppColors.textMuted),
            const SizedBox(height: 16),
            Text(
              'Select a Lesson',
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                color: AppColors.textSecondary,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Choose a lesson from the sidebar to view its content.',
              style: Theme.of(
                context,
              ).textTheme.bodyLarge?.copyWith(color: AppColors.textMuted),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildResourcesList(BuildContext context, List<Resource> resources) {
    return ListView.separated(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: resources.length,
      separatorBuilder: (_, _) => const SizedBox(height: 8),
      itemBuilder: (context, index) =>
          _ResourceListItem(resource: resources[index]),
    );
  }
}

class _LessonListItem extends StatelessWidget {
  final Lesson lesson;
  final bool isSelected;
  final VoidCallback onTap;
  final bool canManage;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;

  const _LessonListItem({
    required this.lesson,
    required this.isSelected,
    required this.onTap,
    this.canManage = false,
    this.onEdit,
    this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: isSelected
                ? AppColors.primary.withValues(alpha: 0.05)
                : Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: isSelected ? AppColors.primary : AppColors.border,
              width: isSelected ? 2 : 1,
            ),
            boxShadow: isSelected ? AppTheme.softShadow : null,
          ),
          child: Row(
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  gradient: isSelected ? AppTheme.brandGradient : null,
                  color: isSelected ? null : AppColors.surfaceMuted,
                  borderRadius: BorderRadius.circular(8),
                  border: isSelected
                      ? null
                      : Border.all(color: AppColors.border),
                ),
                child: Center(
                  child: Text(
                    '${lesson.lessonNumber}',
                    style: Theme.of(context).textTheme.labelLarge?.copyWith(
                      color: isSelected
                          ? Colors.white
                          : AppColors.textSecondary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  lesson.title,
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: isSelected
                        ? AppColors.primary
                        : AppColors.textPrimary,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (isSelected && !canManage)
                Icon(
                  Icons.check_circle_rounded,
                  color: AppColors.primary,
                  size: 20,
                ),
              if (canManage)
                PopupMenuButton<String>(
                  tooltip: 'Lesson actions',
                  padding: EdgeInsets.zero,
                  icon: const Icon(
                    Icons.more_vert_rounded,
                    color: AppColors.textMuted,
                    size: 20,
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
                        title: Text('Edit lesson'),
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
                          'Delete lesson',
                          style: TextStyle(color: AppColors.danger),
                        ),
                      ),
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

class _ResourceListItem extends StatelessWidget {
  final Resource resource;

  const _ResourceListItem({required this.resource});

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
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.white,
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
                  _getIconData(resource.resourceType.iconName),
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
                      resource.title,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.surfaceMuted,
                            borderRadius: BorderRadius.circular(4),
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
                        if (resource.fileSize != null) ...[
                          const SizedBox(width: 8),
                          Text(
                            resource.formattedFileSize,
                            style: Theme.of(context).textTheme.labelSmall
                                ?.copyWith(color: AppColors.textMuted),
                          ),
                        ],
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

// Also need LessonDetailScreen
class LessonDetailScreen extends StatefulWidget {
  final String lessonId;

  const LessonDetailScreen({super.key, required this.lessonId});

  @override
  State<LessonDetailScreen> createState() => _LessonDetailScreenState();
}

class _LessonDetailScreenState extends State<LessonDetailScreen> {
  Lesson? _lesson;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadLesson();
    });
  }

  Future<void> _loadLesson() async {
    final lesson = await context.read<AcademicService>().getLesson(
      widget.lessonId,
    );
    if (!mounted) return;
    setState(() {
      _lesson = lesson;
      _isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final lesson = _lesson;
    if (lesson != null) {
      return ChapterLessonScreen(chapterId: lesson.chapterId);
    }

    return SiteScaffold(
      currentPath: '/lesson/${widget.lessonId}',
      sections: [
        Section(
          top: 100,
          bottom: 100,
          child: Center(
            child: _isLoading
                ? const CircularProgressIndicator()
                : Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.menu_book_outlined,
                        size: 56,
                        color: AppColors.textMuted,
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'Lesson not found',
                        style: Theme.of(context).textTheme.headlineSmall
                            ?.copyWith(
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary,
                            ),
                      ),
                      const SizedBox(height: 16),
                      OutlinedButton.icon(
                        onPressed: () =>
                            Navigator.of(context).pushNamed('/learning'),
                        icon: const Icon(Icons.school_outlined),
                        label: const Text('Browse subjects'),
                      ),
                    ],
                  ),
          ),
        ),
      ],
    );
  }
}
