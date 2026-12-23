import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/academic.dart';
import '../../services/academic_service.dart';
import '../../theme.dart';
import '../../utils/navigation.dart';
import '../../widgets/buttons.dart';
import '../../widgets/reveal.dart';
import '../../widgets/responsive.dart';
import '../../widgets/section_heading.dart';
import '../../widgets/subject_listing_card.dart';

/// Shows real subjects from the Supabase curriculum instead of hardcoded
/// sample courses.
class FeaturedCoursesSection extends StatefulWidget {
  const FeaturedCoursesSection({super.key});

  @override
  State<FeaturedCoursesSection> createState() => _FeaturedCoursesSectionState();
}

class _FeaturedCoursesSectionState extends State<FeaturedCoursesSection> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final service = _academicOf(context, listen: false);
      if (service != null &&
          service.catalogue.isEmpty &&
          service.errorMessage == null) {
        service.loadCatalogue();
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
    final featured =
        service?.catalogue.take(4).toList() ?? const <SubjectListing>[];
    return Section(
      top: 84,
      bottom: 92,
      child: ContentWidth(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            LayoutBuilder(
              builder: (context, constraints) {
                const heading = SectionHeading(
                  eyebrow: 'From the curriculum',
                  title: 'Start with a subject from your programme',
                  subtitle:
                      'Real subjects, semesters and professors from the club curriculum. Open a subject to see its chapters and lessons.',
                );
                if (constraints.maxWidth < 720) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      heading,
                      const SizedBox(height: 18),
                      TextArrowLink(
                        label: 'Browse all subjects',
                        onPressed: () => goTo(context, '/courses'),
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
                        label: 'Browse all subjects',
                        onPressed: () => goTo(context, '/courses'),
                      ),
                    ),
                  ],
                );
              },
            ),
            const SizedBox(height: 36),
            if (featured.isEmpty)
              _buildPlaceholder(context, service)
            else
              LayoutBuilder(
                builder: (context, constraints) {
                  final width = constraints.maxWidth;
                  final columns = width >= 1100 ? 4 : (width >= 620 ? 2 : 1);
                  const gap = 18.0;
                  final cardWidth = (width - gap * (columns - 1)) / columns;
                  return Wrap(
                    spacing: gap,
                    runSpacing: gap,
                    children: [
                      for (final listing in featured)
                        Reveal(
                          child: SubjectListingCard(
                            listing: listing,
                            width: cardWidth,
                            height: 310,
                          ),
                        ),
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
      padding: const EdgeInsets.symmetric(vertical: 36, horizontal: 24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          if (service != null && !failed)
            const CircularProgressIndicator()
          else if (failed)
            const Icon(
              Icons.cloud_off_rounded,
              color: AppColors.textMuted,
              size: 32,
            ),
          const SizedBox(height: 14),
          Text(
            failed
                ? 'The curriculum could not be loaded right now. Open the learning hub to try again.'
                : service == null
                ? 'Open the course catalogue to browse subjects.'
                : 'Loading subjects from the database...',
            textAlign: TextAlign.center,
            style: Theme.of(
              context,
            ).textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary),
          ),
          const SizedBox(height: 12),
          TextButton(
            onPressed: failed ? () => service!.loadCatalogue() : null,
            child: const Text('Retry'),
          ),
        ],
      ),
    );
  }
}
