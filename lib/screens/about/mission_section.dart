import 'package:flutter/material.dart';

import '../../theme.dart';
import '../../widgets/responsive.dart';
import '../../widgets/section_heading.dart';

class MissionSection extends StatelessWidget {
  const MissionSection({super.key});

  @override
  Widget build(BuildContext context) {
    return Section(
      color: Colors.white,
      top: 92,
      bottom: 92,
      child: ContentWidth(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final wide = constraints.maxWidth >= 940;
            final copy = Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SectionHeading(
                  eyebrow: 'What this site is',
                  title: 'A clear place to study telecom engineering',
                  subtitle:
                      'Telecom engineering covers everything from signals and circuits to networks, microcontrollers and communication systems. This hub gathers that curriculum in one place.',
                ),
                const SizedBox(height: 24),
                Text(
                  'The site is built for telecom engineering students who want their subjects, chapters and lecture materials in one place, for engineers who want to revisit a topic, and for anyone curious about how networks work.',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    fontSize: 15,
                    height: 1.75,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  'Subjects are grouped by academic year and semester. Each subject can hold its own chapters and lessons, along with slides and PDF files linked directly to the topic they explain.',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    fontSize: 15,
                    height: 1.75,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            );

            const whatWeDo = _WhatWeDo();

            if (!wide) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [copy, const SizedBox(height: 40), whatWeDo],
              );
            }
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(flex: 6, child: copy),
                const SizedBox(width: 56),
                const Expanded(flex: 5, child: whatWeDo),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _WhatWeDo extends StatelessWidget {
  const _WhatWeDo();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(26),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFF2F7FE), Color(0xFFF9FBFE)],
        ),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'WHAT YOU WILL FIND',
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
              letterSpacing: 1.6,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(height: 20),
          const _Pillar(
            icon: Icons.account_tree_outlined,
            title: 'Curriculum by year and semester',
            description:
                'Browse subjects with their codes, credits and professors, grouped the way your programme is.',
          ),
          const _Pillar(
            icon: Icons.menu_book_outlined,
            title: 'Chapters and lessons',
            description:
                'Open a subject to see the chapters inside it and the lessons for each chapter.',
          ),
          const _Pillar(
            icon: Icons.folder_open_rounded,
            title: 'Slides and PDF files',
            description:
                'Lecture slides and PDF notes are stored as resources and shown on the matching subject or chapter page.',
            isLast: true,
          ),
          const SizedBox(height: 10),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.navy,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.lock_open_rounded,
                  size: 18,
                  color: AppColors.accentSoft,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Free and open to browse. No certificates or fees.',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Colors.white,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Pillar extends StatelessWidget {
  const _Pillar({
    required this.icon,
    required this.title,
    required this.description,
    this.isLast = false,
  });

  final IconData icon;
  final String title;
  final String description;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: isLast ? 20 : 22),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppColors.border),
            ),
            child: Icon(icon, size: 18, color: AppColors.primary),
          ),
          const SizedBox(width: 13),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  description,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    fontSize: 12.5,
                    height: 1.6,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
