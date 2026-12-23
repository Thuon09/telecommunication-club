import 'package:flutter/material.dart';

import '../../theme.dart';
import '../../utils/navigation.dart';
import '../../widgets/backgrounds.dart';
import '../../widgets/buttons.dart';
import '../../widgets/reveal.dart';
import '../../widgets/responsive.dart';
import '../../widgets/site_scaffold.dart';
import 'hero_visual.dart';
import 'stats_bar.dart';

class HeroSection extends StatelessWidget {
  const HeroSection({super.key});

  @override
  Widget build(BuildContext context) {
    final horizontal = horizontalPaddingFor(context.screenWidth);

    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(gradient: AppTheme.heroGradient),
      child: Stack(
        children: [
          const Positioned.fill(
            child: IgnorePointer(
              child: CustomPaint(
                painter: GridPainter(
                  color: Color(0x0AFFFFFF),
                  spacing: 54,
                  dotColor: Color(0x14FFFFFF),
                ),
              ),
            ),
          ),
          const Positioned(
            top: -190,
            right: -130,
            child: GlowOrb(size: 560, opacity: 0.22),
          ),
          const Positioned(
            bottom: -240,
            left: -160,
            child: GlowOrb(
              size: 560,
              color: AppColors.primary,
              opacity: 0.4,
            ),
          ),
          if (!context.isMobile)
            Positioned(
              right: -80,
              top: 40,
              child: SignalRings(size: 660, animate: !context.reduceMotion),
            ),
          ContentWidth(
            padding: EdgeInsets.only(
              top: heroTopPadding(context),
              bottom: 56,
              left: horizontal,
              right: horizontal,
            ),
            child: Column(
              children: [
                LayoutBuilder(
                  builder: (context, constraints) {
                    final wide = constraints.maxWidth >= 980;
                    if (!wide) {
                      return const Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          HeroCopy(),
                          SizedBox(height: 44),
                          HeroVisual(compact: true),
                          SizedBox(height: 36),
                          StatsBar(),
                        ],
                      );
                    }
                    return const Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Expanded(flex: 6, child: HeroCopy()),
                        SizedBox(width: 24),
                        Expanded(flex: 5, child: HeroVisual()),
                        SizedBox(width: 8),
                      ],
                    );
                  },
                ),
                if (!context.isMobile) ...[
                  const SizedBox(height: 64),
                  const StatsBar(),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class HeroCopy extends StatelessWidget {
  const HeroCopy({super.key});

  @override
  Widget build(BuildContext context) {
    final display = context.isMobile
        ? Theme.of(context).textTheme.displaySmall
        : Theme.of(context).textTheme.displayLarge;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Reveal(
          child: Eyebrow(
            label: 'Free telecom engineering learning hub',
            icon: Icons.school_outlined,
            dark: true,
          ),
        ),
        const SizedBox(height: 24),
        Reveal(
          delay: const Duration(milliseconds: 70),
          child: Text.rich(
            TextSpan(
              children: [
                const TextSpan(text: 'Learn telecom.\n'),
                TextSpan(
                  text: 'Build what’s next.',
                  style: TextStyle(color: AppColors.accentSoft),
                ),
              ],
            ),
            style: display?.copyWith(color: Colors.white),
          ),
        ),
        const SizedBox(height: 22),
        const Reveal(
          delay: Duration(milliseconds: 140),
          child: Text(
            'A learning hub for telecom engineering students, working engineers and anyone curious about how networks work. Explore the curriculum by academic year and semester, then study the slides and PDFs attached to each subject.',
            style: TextStyle(
              fontSize: 17,
              height: 1.7,
              color: Color(0xB3FFFFFF),
              fontWeight: FontWeight.w400,
            ),
          ),
        ),
        const SizedBox(height: 32),
        const Reveal(
          delay: Duration(milliseconds: 210),
          child: Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [_HeroPrimaryButton(), _HeroSecondaryButton()],
          ),
        ),
      ],
    );
  }
}

class _HeroPrimaryButton extends StatelessWidget {
  const _HeroPrimaryButton();

  @override
  Widget build(BuildContext context) {
    return FilledButton(
      onPressed: () => goTo(context, '/courses'),
      style: FilledButton.styleFrom(
        minimumSize: const Size(0, 54),
        padding: const EdgeInsets.symmetric(horizontal: 26),
        backgroundColor: Colors.white,
        foregroundColor: AppColors.navy,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'Explore courses',
            style: Theme.of(
              context,
            ).textTheme.labelLarge?.copyWith(color: AppColors.navy),
          ),
          const SizedBox(width: 9),
          const Icon(
            Icons.arrow_forward_rounded,
            size: 18,
            color: AppColors.navy,
          ),
        ],
      ),
    );
  }
}

class _HeroSecondaryButton extends StatelessWidget {
  const _HeroSecondaryButton();

  @override
  Widget build(BuildContext context) {
    return OutlinedButton(
      onPressed: () => goTo(context, '/learning'),
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(0, 54),
        padding: const EdgeInsets.symmetric(horizontal: 26),
        foregroundColor: Colors.white,
        side: BorderSide(color: Colors.white.withValues(alpha: 0.26)),
      ),
      child: const Text('Browse curriculum'),
    );
  }
}
