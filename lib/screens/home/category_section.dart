import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/academic.dart';
import '../../services/academic_service.dart';
import '../../theme.dart';
import '../../utils/navigation.dart';
import '../../widgets/buttons.dart';
import '../../widgets/responsive.dart';
import '../../widgets/section_heading.dart';

/// "Browse by year" section backed by the real `academic_years` table.
class CategorySection extends StatefulWidget {
  const CategorySection({super.key});

  @override
  State<CategorySection> createState() => _CategorySectionState();
}

class _CategorySectionState extends State<CategorySection> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final service = _academicOf(context, listen: false);
      if (service != null &&
          service.years.isEmpty &&
          service.errorMessage == null) {
        service.loadYears();
      }
    });
  }

  AcademicService? _academicOf(BuildContext context, {bool listen = true}) {
    try {
      return Provider.of<AcademicService>(context, listen: listen);
    } catch (_) {
      // Some widget tests render the page without the app providers.
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final service = _academicOf(context);
    final years = service?.years ?? const <AcademicYear>[];
    return Section(
      color: Colors.white,
      top: 84,
      bottom: 84,
      child: ContentWidth(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            LayoutBuilder(
              builder: (context, constraints) {
                const heading = SectionHeading(
                  eyebrow: 'Browse by year',
                  title: 'Pick the year you want to master',
                  subtitle:
                      'Five years of telecommunication engineering, from foundation studies to advanced specialisation. Every subject is loaded from the database.',
                );
                if (constraints.maxWidth < 720) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      heading,
                      const SizedBox(height: 18),
                      TextArrowLink(
                        label: 'Open the learning hub',
                        onPressed: () => goTo(context, '/learning'),
                      ),
                    ],
                  );
                }
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    const Expanded(child: heading),
                    const SizedBox(width: 32),
                    Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: TextArrowLink(
                        label: 'Open the learning hub',
                        onPressed: () => goTo(context, '/learning'),
                      ),
                    ),
                  ],
                );
              },
            ),
            const SizedBox(height: 36),
            if (years.isEmpty)
              _buildPlaceholder(context, service)
            else
              LayoutBuilder(
                builder: (context, constraints) {
                  final width = constraints.maxWidth;
                  final columns = width >= 980 ? 3 : (width >= 620 ? 2 : 1);
                  const gap = 14.0;
                  final tileWidth = (width - gap * (columns - 1)) / columns;
                  return Wrap(
                    spacing: gap,
                    runSpacing: gap,
                    children: [
                      for (final year in years)
                        _YearTile(year: year, width: tileWidth),
                    ],
                  );
                },
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildPlaceholder(BuildContext context, AcademicService? service) {
    final failed = service?.errorMessage != null;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 32, horizontal: 24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          if (service != null && !failed) const CircularProgressIndicator(),
          if (service != null && !failed) const SizedBox(height: 12),
          Text(
            failed
                ? 'Academic years could not be loaded right now.'
                : service == null
                ? 'Open the learning hub to browse academic years.'
                : 'Loading academic years...',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
          if (failed)
            TextButton(
              onPressed: () => service!.loadYears(),
              child: const Text('Retry'),
            ),
        ],
      ),
    );
  }
}

class _YearTile extends StatefulWidget {
  const _YearTile({required this.year, required this.width});

  final AcademicYear year;
  final double width;

  @override
  State<_YearTile> createState() => _YearTileState();
}

class _YearTileState extends State<_YearTile> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final year = widget.year;
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        onTap: () => goTo(context, '/year/${year.id}'),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          width: widget.width,
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: _hovered
                ? AppColors.primary.withValues(alpha: 0.035)
                : Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: _hovered
                  ? AppColors.primary.withValues(alpha: 0.35)
                  : AppColors.border,
            ),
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
                alignment: Alignment.center,
                child: Text(
                  'Y${year.yearNumber}',
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                    fontSize: 16,
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      year.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      year.description.isEmpty
                          ? '${year.yearNumber} academic year'
                          : year.description,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        fontSize: 12,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Icon(
                Icons.arrow_forward_rounded,
                size: 17,
                color: _hovered ? AppColors.primary : AppColors.textMuted,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
