import 'package:flutter/material.dart';

import '../../theme.dart';
import '../../widgets/responsive.dart';

/// Summary of what the learning hub actually offers.
class StatsBar extends StatelessWidget {
  const StatsBar({super.key});

  @override
  Widget build(BuildContext context) {
    const stats = <StatData>[
      (value: '5', label: 'Academic years'),
      (value: '2', label: 'Semesters per year'),
      (value: 'PDF / PPT', label: 'Slides & study files'),
      (value: 'Free', label: 'Open to browse'),
    ];
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.white),
        boxShadow: AppTheme.cardShadow,
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final compact = constraints.maxWidth < 680;
          if (compact) {
            return Column(
              children: [
                Row(
                  children: [
                    Expanded(child: _StatItem(data: stats[0])),
                    Expanded(child: _StatItem(data: stats[1])),
                  ],
                ),
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 14),
                  child: Divider(height: 1),
                ),
                Row(
                  children: [
                    Expanded(child: _StatItem(data: stats[2])),
                    Expanded(child: _StatItem(data: stats[3])),
                  ],
                ),
              ],
            );
          }
          return Row(
            children: [
              for (var i = 0; i < stats.length; i++) ...[
                Expanded(child: _StatItem(data: stats[i])),
                if (i != stats.length - 1)
                  Container(width: 1, height: 40, color: AppColors.border),
              ],
            ],
          );
        },
      ),
    );
  }
}

typedef StatData = ({String value, String label});

class _StatItem extends StatelessWidget {
  const _StatItem({required this.data});

  final StatData data;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            data.value,
            style: Theme.of(context).textTheme.headlineMedium?.copyWith(
              fontSize: context.isMobile ? 24 : 28,
              color: AppColors.primary,
              letterSpacing: -0.8,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            data.label,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              fontSize: 12,
              color: AppColors.textMuted,
            ),
          ),
        ],
      ),
    );
  }
}
