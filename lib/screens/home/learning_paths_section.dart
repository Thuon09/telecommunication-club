import 'package:flutter/material.dart';

import '../../data/site_data.dart';
import '../../theme.dart';
import '../../utils/navigation.dart';
import '../../widgets/backgrounds.dart';
import '../../widgets/buttons.dart';
import '../../widgets/responsive.dart';
import '../../widgets/section_heading.dart';

class LearningPathsSection extends StatelessWidget {
  const LearningPathsSection({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(gradient: AppTheme.darkPanelGradient),
      child: Stack(
        children: [
          const Positioned.fill(
            child: IgnorePointer(
              child: CustomPaint(
                painter: GridPainter(
                  color: Color(0x08FFFFFF),
                  spacing: 56,
                  dotColor: Color(0x10FFFFFF),
                ),
              ),
            ),
          ),
          const Positioned(
            top: -180,
            right: -140,
            child: GlowOrb(size: 480, opacity: 0.16),
          ),
          Section(
            top: 92,
            bottom: 96,
            child: ContentWidth(
              child: Column(
                children: [
                  const SectionHeading(
                    eyebrow: 'How it works',
                    title: 'From year to subject to study file',
                    subtitle:
                        'Start with the curriculum, open a subject, then study its chapters and attached slides or PDFs.',
                    align: CrossAxisAlignment.center,
                    dark: true,
                    maxSubtitleWidth: 600,
                  ),
                  const SizedBox(height: 44),
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final width = constraints.maxWidth;
                      final columns = width >= 900 ? 3 : 1;
                      const gap = 20.0;
                      final cardWidth = (width - gap * (columns - 1)) / columns;
                      return Wrap(
                        spacing: gap,
                        runSpacing: gap,
                        children: [
                          for (final path in learningPaths)
                            _PathCard(path: path, width: cardWidth),
                        ],
                      );
                    },
                  ),
                  const SizedBox(height: 32),
                  TextArrowLink(
                    label: 'Open the learning hub',
                    dark: true,
                    onPressed: () => goTo(context, '/learning'),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PathCard extends StatefulWidget {
  const _PathCard({required this.path, required this.width});

  final LearningPath path;
  final double width;

  @override
  State<_PathCard> createState() => _PathCardState();
}

class _PathCardState extends State<_PathCard> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        width: widget.width,
        padding: const EdgeInsets.all(26),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: _hovered ? 0.075 : 0.045),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: Colors.white.withValues(alpha: _hovered ? 0.22 : 0.1),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                    gradient: AppTheme.brandGradient,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(widget.path.icon, size: 22, color: Colors.white),
                ),
                const Spacer(),
                Text(
                  widget.path.step,
                  style: Theme.of(context).textTheme.displaySmall?.copyWith(
                    fontSize: 40,
                    color: Colors.white.withValues(alpha: 0.12),
                    letterSpacing: -1,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
            Text(
              widget.path.title,
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                color: Colors.white,
                fontSize: 20,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              widget.path.description,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Colors.white.withValues(alpha: 0.62),
                height: 1.65,
                fontSize: 13.5,
              ),
            ),
            const SizedBox(height: 22),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.06),
                borderRadius: BorderRadius.circular(100),
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.1),
                ),
              ),
              child: Text(
                widget.path.meta,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  fontSize: 10.5,
                  color: AppColors.accentSoft,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
