import 'package:flutter/material.dart';

import '../../data/site_data.dart';
import '../../theme.dart';
import '../../widgets/responsive.dart';
import '../../widgets/section_heading.dart';

class ValuesSection extends StatelessWidget {
  const ValuesSection({super.key});

  @override
  Widget build(BuildContext context) {
    return Section(
      top: 84,
      bottom: 84,
      child: ContentWidth(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SectionHeading(
              eyebrow: 'How we approach it',
              title: 'Four principles behind the hub',
              subtitle:
                  'Simple rules for how the curriculum and study materials are organised.',
            ),
            const SizedBox(height: 36),
            LayoutBuilder(
              builder: (context, constraints) {
                final width = constraints.maxWidth;
                final columns = width >= 1000
                    ? 4
                    : (width >= 600 ? 2 : 1);
                const gap = 16.0;
                final cardWidth = (width - gap * (columns - 1)) / columns;
                return Wrap(
                  spacing: gap,
                  runSpacing: gap,
                  children: [
                    for (final value in clubValues)
                      _ValueCard(value: value, width: cardWidth),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _ValueCard extends StatelessWidget {
  const _ValueCard({required this.value, required this.width});

  final ValueItem value;
  final double width;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.07),
              borderRadius: BorderRadius.circular(11),
            ),
            child: Icon(value.icon, size: 20, color: AppColors.primary),
          ),
          const SizedBox(height: 18),
          Text(
            value.title,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              fontSize: 15.5,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            value.description,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              fontSize: 13,
              height: 1.6,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}
