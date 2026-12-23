import 'package:flutter/material.dart';

import '../../theme.dart';
import '../../utils/navigation.dart';
import '../../widgets/backgrounds.dart';
import '../../widgets/buttons.dart';
import '../../widgets/responsive.dart';
import '../../widgets/site_scaffold.dart';

class AboutHero extends StatelessWidget {
  const AboutHero({super.key});

  @override
  Widget build(BuildContext context) {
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
            top: -170,
            right: -110,
            child: GlowOrb(size: 500, opacity: 0.2),
          ),
          const Positioned(
            bottom: -230,
            left: -170,
            child: GlowOrb(
              size: 520,
              color: AppColors.primary,
              opacity: 0.4,
            ),
          ),
          if (!context.isMobile)
            Positioned(
              right: -100,
              bottom: -140,
              child: SignalRings(size: 520, animate: !context.reduceMotion),
            ),
          ContentWidth(
            padding: EdgeInsets.only(
              top: heroTopPadding(context),
              bottom: 72,
              left: horizontalPaddingFor(context.screenWidth),
              right: horizontalPaddingFor(context.screenWidth),
            ),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 760),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Eyebrow(
                    label: 'Free telecom engineering learning hub',
                    icon: Icons.school_outlined,
                    dark: true,
                  ),
                  const SizedBox(height: 22),
                  Text(
                    'Telecom engineering, easier to study.',
                    style:
                        (context.isMobile
                                ? Theme.of(context).textTheme.headlineLarge
                                : Theme.of(context).textTheme.displayMedium)
                            ?.copyWith(color: Colors.white, height: 1.1),
                  ),
                  const SizedBox(height: 20),
                  Text(
                    'This site is a free learning hub for telecom engineering students, working engineers and anyone curious about the field. It brings the curriculum — academic years, semesters and subjects — into one place, with slides and PDFs attached to the topics they belong to.',
                    style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                      color: Colors.white.withValues(alpha: 0.68),
                      fontSize: 16,
                      height: 1.75,
                    ),
                  ),
                  const SizedBox(height: 28),
                  Wrap(
                    spacing: 12,
                    runSpacing: 12,
                    children: [
                      FilledButton(
                        onPressed: () => goTo(context, '/learning'),
                        style: FilledButton.styleFrom(
                          minimumSize: const Size(0, 52),
                          padding: const EdgeInsets.symmetric(horizontal: 26),
                          backgroundColor: Colors.white,
                          foregroundColor: AppColors.navy,
                        ),
                        child: const Text('Browse curriculum'),
                      ),
                      OutlinedButton(
                        onPressed: () => goTo(context, '/courses'),
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size(0, 52),
                          padding: const EdgeInsets.symmetric(horizontal: 24),
                          foregroundColor: Colors.white,
                          side: BorderSide(
                            color: Colors.white.withValues(alpha: 0.24),
                          ),
                        ),
                        child: const Text('Browse courses'),
                      ),
                    ],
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
