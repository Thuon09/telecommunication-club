import 'package:flutter/material.dart';

import '../../theme.dart';
import '../../widgets/responsive.dart';
import '../../widgets/section_heading.dart';

class _Audience {
  const _Audience({
    required this.icon,
    required this.title,
    required this.description,
  });

  final IconData icon;
  final String title;
  final String description;
}

const _audiences = <_Audience>[
  _Audience(
    icon: Icons.school_outlined,
    title: 'Telecom engineering students',
    description:
        'Follow your syllabus by academic year and semester, then catch up on a subject with the slides and PDFs shared for it.',
  ),
  _Audience(
    icon: Icons.engineering_outlined,
    title: 'Working engineers',
    description:
        'Refresh a topic you have not touched since university, or look up a subject before a project or interview.',
  ),
  _Audience(
    icon: Icons.explore_outlined,
    title: 'Curious learners',
    description:
        'Understand how signals, networks and communication systems work, without paying for a course or committing to a schedule.',
  ),
];

/// Honest "who is this for" section, replacing fabricated testimonials.
class AudienceSection extends StatelessWidget {
  const AudienceSection({super.key});

  @override
  Widget build(BuildContext context) {
    return Section(
      color: Colors.white,
      top: 92,
      bottom: 92,
      child: ContentWidth(
        child: Column(
          children: [
            const SectionHeading(
              eyebrow: 'Who it is for',
              title: 'Built for anyone who wants to learn telecom',
              subtitle:
                  'The hub is open to telecom engineering students, working engineers and people who are simply interested in the field.',
              align: CrossAxisAlignment.center,
            ),
            const SizedBox(height: 42),
            LayoutBuilder(
              builder: (context, constraints) {
                final cards = [
                  for (final audience in _audiences)
                    _AudienceCard(audience: audience),
                ];
                if (constraints.maxWidth < 880) {
                  return Column(
                    children: [
                      for (var i = 0; i < cards.length; i++) ...[
                        cards[i],
                        if (i != cards.length - 1)
                          const SizedBox(height: 16),
                      ],
                    ],
                  );
                }
                return IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (var i = 0; i < cards.length; i++) ...[
                        Expanded(child: cards[i]),
                        if (i != cards.length - 1)
                          const SizedBox(width: 18),
                      ],
                    ],
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _AudienceCard extends StatelessWidget {
  const _AudienceCard({required this.audience});

  final _Audience audience;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(26),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(audience.icon, size: 22, color: AppColors.primary),
          ),
          const SizedBox(height: 18),
          Text(
            audience.title,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              fontSize: 17,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            audience.description,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              fontSize: 14.5,
              height: 1.7,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}
