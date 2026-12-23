import 'package:flutter/material.dart';

import '../theme.dart';
import '../utils/navigation.dart';
import 'backgrounds.dart';
import 'buttons.dart';
import 'responsive.dart';

/// Brand call-to-action band, shared by the home and about pages.
class JoinBannerSection extends StatelessWidget {
  const JoinBannerSection({super.key});

  @override
  Widget build(BuildContext context) {
    return Section(
      top: 24,
      bottom: 92,
      child: ContentWidth(
        child: Container(
          padding: EdgeInsets.all(context.isMobile ? 28 : 46),
          decoration: BoxDecoration(
            gradient: AppTheme.brandGradient,
            borderRadius: BorderRadius.circular(26),
            boxShadow: AppTheme.glowShadow,
          ),
          child: Stack(
            children: [
              const Positioned.fill(
                child: IgnorePointer(
                  child: CustomPaint(
                    painter: GridPainter(
                      color: Color(0x14FFFFFF),
                      spacing: 40,
                    ),
                  ),
                ),
              ),
              const Positioned(
                right: -40,
                top: -80,
                child: GlowOrb(size: 280, color: Colors.white, opacity: 0.16),
              ),
              LayoutBuilder(
                builder: (context, constraints) {
                  final wide = constraints.maxWidth >= 820;
                  final copy = Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Eyebrow(
                        label: 'Free to browse · All levels welcome',
                        dark: true,
                      ),
                      const SizedBox(height: 18),
                      Text(
                        'Start with the curriculum.',
                        style:
                            (context.isMobile
                                    ? Theme.of(context).textTheme.headlineMedium
                                    : Theme.of(context).textTheme.displaySmall)
                                ?.copyWith(color: Colors.white),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'Explore subjects by academic year and semester, open chapters, and study the slides and PDFs attached to each topic. No account needed to browse.',
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: Colors.white.withValues(alpha: 0.82),
                          fontSize: 15.5,
                        ),
                      ),
                    ],
                  );
                  final actions = Column(
                    crossAxisAlignment: wide
                        ? CrossAxisAlignment.end
                        : CrossAxisAlignment.start,
                    children: [
                      FilledButton(
                        onPressed: () => goTo(context, '/learning'),
                        style: FilledButton.styleFrom(
                          minimumSize: const Size(0, 54),
                          padding: const EdgeInsets.symmetric(horizontal: 28),
                          backgroundColor: Colors.white,
                          foregroundColor: AppColors.navy,
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              'Browse the learning hub',
                              style: Theme.of(context).textTheme.labelLarge
                                  ?.copyWith(color: AppColors.navy),
                            ),
                            const SizedBox(width: 9),
                            const Icon(
                              Icons.arrow_forward_rounded,
                              size: 18,
                              color: AppColors.navy,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),
                      Text(
                        'Browse by year, semester and subject',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: Colors.white.withValues(alpha: 0.7),
                          fontSize: 12,
                        ),
                      ),
                    ],
                  );

                  if (!wide) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [copy, const SizedBox(height: 28), actions],
                    );
                  }
                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Expanded(flex: 6, child: copy),
                      const SizedBox(width: 40),
                      actions,
                    ],
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}
