import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../data/site_data.dart';
import '../../theme.dart';
import '../../utils/navigation.dart';
import '../../widgets/faq_list.dart';
import '../../widgets/responsive.dart';
import '../../widgets/section_heading.dart';

class FaqSection extends StatelessWidget {
  const FaqSection({super.key});

  @override
  Widget build(BuildContext context) {
    return Section(
      color: Colors.white,
      top: 88,
      bottom: 88,
      child: ContentWidth(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final wide = constraints.maxWidth >= 900;
            final intro = Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SectionHeading(
                  eyebrow: 'Questions',
                  title: 'Common questions about the hub',
                  subtitle:
                      'Still unsure about something? Send a note and we will get back to you.',
                ),
                const SizedBox(height: 28),
                Container(
                  padding: const EdgeInsets.all(22),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [Color(0xFFF1F7FE), Color(0xFFF8FBFE)],
                    ),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(
                        Icons.forum_outlined,
                        size: 24,
                        color: AppColors.primary,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'Get in touch',
                        style: Theme.of(context).textTheme.titleMedium
                            ?.copyWith(fontSize: 16),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Email us with a question, a correction or a subject you would like to see added. There are no silly questions here.',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          fontSize: 12.5,
                          height: 1.6,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 16),
                      Wrap(
                        spacing: 10,
                        runSpacing: 10,
                        children: [
                          FilledButton(
                            onPressed: () => launchUrl(
                              Uri(
                                scheme: 'mailto',
                                path: 'hello@telecomclub.org',
                                queryParameters: {
                                  'subject': 'A question about the club',
                                },
                              ),
                            ),
                            style: FilledButton.styleFrom(
                              minimumSize: const Size(0, 44),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 18,
                              ),
                            ),
                            child: const Text('Email the club'),
                          ),
                          OutlinedButton(
                            onPressed: () => goTo(context, '/learning'),
                            style: OutlinedButton.styleFrom(
                              minimumSize: const Size(0, 44),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 18,
                              ),
                            ),
                            child: const Text('Browse curriculum'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            );

            final list = FaqList(items: faqs);

            if (!wide) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [intro, const SizedBox(height: 36), list],
              );
            }
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(flex: 4, child: intro),
                const SizedBox(width: 56),
                Expanded(flex: 6, child: list),
              ],
            );
          },
        ),
      ),
    );
  }
}
