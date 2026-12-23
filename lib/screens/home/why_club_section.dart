import 'package:flutter/material.dart';

import '../../data/site_data.dart';
import '../../theme.dart';
import '../../widgets/responsive.dart';
import '../../widgets/section_heading.dart';
import 'dashboard_preview.dart';

class WhyClubSection extends StatelessWidget {
  const WhyClubSection({super.key});

  @override
  Widget build(BuildContext context) {
    return Section(
      color: Colors.white,
      top: 92,
      bottom: 92,
      child: ContentWidth(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final wide = constraints.maxWidth >= 960;
            final copy = Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SectionHeading(
                  eyebrow: 'Why use this hub',
                  title: 'Telecom learning, organised clearly',
                  subtitle:
                      'Instead of scattered folders and half-finished playlists, the curriculum is grouped by academic year, semester and subject — with the study files attached to the right topic.',
                ),
                const SizedBox(height: 36),
                for (var i = 0; i < clubFeatures.length; i++) ...[
                  _FeatureRow(feature: clubFeatures[i]),
                  if (i != clubFeatures.length - 1)
                    const SizedBox(height: 26),
                ],
              ],
            );
            const visual = DashboardPreview();

            if (!wide) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [copy, const SizedBox(height: 48), visual],
              );
            }
            return Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(flex: 6, child: copy),
                const SizedBox(width: 64),
                const Expanded(flex: 5, child: visual),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _FeatureRow extends StatelessWidget {
  const _FeatureRow({required this.feature});

  final Feature feature;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                AppColors.primary.withValues(alpha: 0.09),
                AppColors.accent.withValues(alpha: 0.09),
              ],
            ),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: AppColors.primary.withValues(alpha: 0.08),
            ),
          ),
          child: Icon(feature.icon, size: 21, color: AppColors.primary),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                feature.title,
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                feature.description,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  fontSize: 14,
                  height: 1.6,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
