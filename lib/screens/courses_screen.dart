import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/academic.dart';
import '../services/academic_service.dart';
import '../theme.dart';
import '../widgets/responsive.dart';
import '../widgets/site_scaffold.dart';
import '../widgets/subject_listing_card.dart';
import 'courses/course_filter_bar.dart';
import 'courses/courses_header.dart';

/// Course catalogue backed by the real `subjects` table in Supabase
/// (joined with `semesters` and `academic_years`). No hardcoded courses.
class CoursesScreen extends StatefulWidget {
  const CoursesScreen({super.key, this.initialCategory, this.initialQuery});

  final String? initialCategory;
  final String? initialQuery;

  @override
  State<CoursesScreen> createState() => _CoursesScreenState();
}

class _CoursesScreenState extends State<CoursesScreen> {
  late final TextEditingController _searchController;
  String _query = '';
  int? _year;
  int? _semester;

  @override
  void initState() {
    super.initState();
    _query = widget.initialQuery?.trim() ?? '';
    _searchController = TextEditingController(text: _query);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<AcademicService>().loadCatalogue();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<SubjectListing> _filtered(List<SubjectListing> all) {
    final query = _query.trim().toLowerCase();
    final results = all.where((listing) {
      if (_year != null && listing.yearNumber != _year) return false;
      if (_semester != null && listing.semesterNumber != _semester) {
        return false;
      }
      if (query.isEmpty) return true;

      final subject = listing.subject;
      final haystack = [
        subject.title,
        subject.code ?? '',
        subject.description,
        subject.professorName ?? '',
        'year ${listing.yearNumber}',
        listing.yearTitle,
        'semester ${listing.semesterNumber}',
        listing.semesterTitle,
      ].join(' ').toLowerCase();
      return haystack.contains(query);
    }).toList();
    return results;
  }

  bool get _hasFilters =>
      _year != null || _semester != null || _query.trim().isNotEmpty;

  void _clearFilters() {
    _searchController.clear();
    setState(() {
      _query = '';
      _year = null;
      _semester = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<AcademicService>(
      builder: (context, service, _) {
        final all = service.catalogue;
        final results = _filtered(all);
        final loading = service.isLoading && all.isEmpty;

        return SiteScaffold(
          currentPath: '/courses',
          sections: [
            CoursesHeader(
              searchController: _searchController,
              subjectCount: all.length,
              onSearch: (value) => setState(() => _query = value),
              onClearSearch: () {
                _searchController.clear();
                setState(() => _query = '');
              },
            ),
            _buildFilterBar(context, results.length, all.isNotEmpty),
            if (loading)
              const Section(
                top: 56,
                bottom: 72,
                child: Center(child: CircularProgressIndicator()),
              )
            else if (all.isEmpty && service.errorMessage != null)
              _buildMessageSection(
                icon: Icons.cloud_off_rounded,
                title: 'Could not load the course catalogue',
                body:
                    service.errorMessage ??
                    'Check your internet connection and try again.',
                actionLabel: 'Try again',
                onAction: () => service.loadCatalogue(),
              )
            else if (all.isEmpty)
              _buildMessageSection(
                icon: Icons.menu_book_outlined,
                title: 'No subjects yet',
                body: 'Add subjects in Supabase Table Editor (public.subjects) and they will appear here automatically.',
                actionLabel: 'Refresh',
                onAction: () => service.loadCatalogue(),
              )
            else if (results.isEmpty)
              _buildMessageSection(
                icon: Icons.search_off_rounded,
                title: 'No subjects match your filters',
                body: 'Try a different keyword, another year or semester, or clear the filters.',
                actionLabel: 'Show all subjects',
                onAction: _clearFilters,
              )
            else
              _buildGrid(context, results),
          ],
        );
      },
    );
  }

  Widget _buildFilterBar(BuildContext context, int count, bool hasData) {
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(
          top: BorderSide(color: AppColors.border),
          bottom: BorderSide(color: AppColors.border),
        ),
      ),
      padding: const EdgeInsets.symmetric(vertical: 20),
      child: ContentWidth(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (_hasFilters)
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: _clearFilters,
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    minimumSize: const Size(0, 32),
                  ),
                  child: const Text('Clear all filters'),
                ),
              ),
            Text(
              'ACADEMIC YEAR',
              style: Theme.of(context).textTheme.labelSmall
                  ?.copyWith(letterSpacing: 1.4, color: AppColors.textMuted),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                FilterPill(
                  label: 'All years',
                  selected: _year == null,
                  onTap: () => setState(() => _year = null),
                ),
                for (var year = 1; year <= 5; year++)
                  FilterPill(
                    label: 'Year $year',
                    selected: _year == year,
                    onTap: () => setState(() => _year = year),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            LayoutBuilder(
              builder: (context, constraints) {
                final semesterFilters = Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      'SEMESTER',
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        letterSpacing: 1.4,
                        color: AppColors.textMuted,
                      ),
                    ),
                    const SizedBox(width: 4),
                    FilterPill(
                      label: 'Any',
                      selected: _semester == null,
                      compact: true,
                      onTap: () => setState(() => _semester = null),
                    ),
                    for (final semester in const [1, 2])
                      FilterPill(
                        label: 'Semester $semester',
                        selected: _semester == semester,
                        compact: true,
                        onTap: () => setState(() => _semester = semester),
                      ),
                  ],
                );
                final countText = Text(
                  hasData
                      ? '$count ${count == 1 ? 'subject' : 'subjects'} found'
                      : '',
                  style: Theme.of(context).textTheme.bodySmall
                      ?.copyWith(fontSize: 12.5, color: AppColors.textMuted),
                );
                if (constraints.maxWidth < 760) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      semesterFilters,
                      const SizedBox(height: 12),
                      countText,
                    ],
                  );
                }
                return Row(
                  children: [
                    Expanded(child: semesterFilters),
                    countText,
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildGrid(BuildContext context, List<SubjectListing> listings) {
    return Section(
      top: 44,
      bottom: 72,
      child: ContentWidth(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.maxWidth;
            final columns = width >= 1000 ? 3 : (width >= 620 ? 2 : 1);
            const gap = 18.0;
            final cardWidth = (width - gap * (columns - 1)) / columns;
            return Wrap(
              spacing: gap,
              runSpacing: gap,
              children: [
                for (final listing in listings)
                  SubjectListingCard(
                    listing: listing,
                    width: cardWidth,
                    height: 360,
                  ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildMessageSection({
    required IconData icon,
    required String title,
    required String body,
    required String actionLabel,
    required VoidCallback onAction,
  }) {
    return Section(
      top: 44,
      bottom: 72,
      child: ContentWidth(
        child: Builder(
          builder: (context) => Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 64, horizontal: 24),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppColors.border),
            ),
            child: Column(
              children: [
                Container(
                  width: 64,
                  height: 64,
                  decoration: const BoxDecoration(
                    color: AppColors.surfaceMuted,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(icon, size: 28, color: AppColors.textMuted),
                ),
                const SizedBox(height: 20),
                Text(
                  title,
                  style: Theme.of(context).textTheme.headlineSmall
                      ?.copyWith(fontSize: 21),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 460),
                  child: Text(
                    body,
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodyMedium
                        ?.copyWith(color: AppColors.textSecondary),
                  ),
                ),
                const SizedBox(height: 22),
                FilledButton(onPressed: onAction, child: Text(actionLabel)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
