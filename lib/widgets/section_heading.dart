import 'package:flutter/material.dart';

import '../theme.dart';
import 'responsive.dart';

class SectionHeading extends StatelessWidget {
  const SectionHeading({
    super.key,
    required this.eyebrow,
    required this.title,
    this.subtitle,
    this.align = CrossAxisAlignment.start,
    this.dark = false,
    this.maxSubtitleWidth = 640,
    this.titleColor,
  });

  final String eyebrow;
  final String title;
  final String? subtitle;
  final CrossAxisAlignment align;
  final bool dark;
  final double maxSubtitleWidth;
  final Color? titleColor;

  @override
  Widget build(BuildContext context) {
    final centered = align == CrossAxisAlignment.center;
    final textAlign = centered ? TextAlign.center : TextAlign.start;

    return Column(
      crossAxisAlignment: align,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 18,
              height: 2,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(2),
                gradient: AppTheme.accentGradient,
              ),
            ),
            const SizedBox(width: 8),
            Text(
              eyebrow.toUpperCase(),
              textAlign: textAlign,
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: dark ? AppColors.accentSoft : AppColors.primary,
                letterSpacing: 1.6,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        Text(
          title,
          textAlign: textAlign,
          style:
              (context.isMobile
                      ? Theme.of(context).textTheme.headlineLarge
                      : Theme.of(context).textTheme.displaySmall)
                  ?.copyWith(
                    color: titleColor ?? (dark ? Colors.white : null),
                  ),
        ),
        if (subtitle != null) ...[
          const SizedBox(height: 14),
          ConstrainedBox(
            constraints: BoxConstraints(maxWidth: maxSubtitleWidth),
            child: Text(
              subtitle!,
              textAlign: textAlign,
              style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                color: dark
                    ? Colors.white.withValues(alpha: 0.7)
                    : AppColors.textSecondary,
              ),
            ),
          ),
        ],
      ],
    );
  }
}
