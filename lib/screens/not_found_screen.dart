import 'package:flutter/material.dart';

import '../theme.dart';
import '../utils/navigation.dart';
import '../widgets/buttons.dart';
import '../widgets/responsive.dart';
import '../widgets/site_scaffold.dart';

class NotFoundScreen extends StatelessWidget {
  const NotFoundScreen({super.key, required this.path});

  final String path;

  @override
  Widget build(BuildContext context) {
    return SiteScaffold(
      currentPath: path,
      sections: [
        Section(
          top: 64,
          bottom: 96,
          child: ContentWidth(
            child: Column(
              children: [
                Text(
                  '404',
                  style: Theme.of(context).textTheme.displayLarge?.copyWith(
                    fontSize: 96,
                    color: AppColors.primary.withValues(alpha: 0.12),
                    letterSpacing: -4,
                  ),
                ),
                Transform.translate(
                  offset: const Offset(0, -28),
                  child: Column(
                    children: [
                      Text(
                        'This signal does not reach anywhere',
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.headlineMedium,
                      ),
                      const SizedBox(height: 10),
                      Text(
                        'The page at $path could not be found. Try the catalogue instead.',
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                      const SizedBox(height: 26),
                      Wrap(
                        spacing: 12,
                        runSpacing: 12,
                        alignment: WrapAlignment.center,
                        children: [
                          GradientButton(
                            label: 'Browse courses',
                            icon: Icons.arrow_forward_rounded,
                            onPressed: () => goTo(context, '/courses'),
                          ),
                          OutlinedButton(
                            onPressed: () => goTo(context, '/'),
                            child: const Text('Back to home'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
