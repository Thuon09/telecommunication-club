import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../theme.dart';
import '../utils/navigation.dart';
import '../widgets/responsive.dart';
import '../widgets/site_scaffold.dart';

enum LegalDocument { privacy, terms, codeOfConduct }

class LegalScreen extends StatelessWidget {
  const LegalScreen({super.key, required this.document});

  final LegalDocument document;

  @override
  Widget build(BuildContext context) {
    final doc = _docFor(document);

    return SiteScaffold(
      currentPath: doc.path,
      sections: [
        Section(
          top: 56,
          bottom: 88,
          child: ContentWidth(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 52,
                      height: 52,
                      decoration: BoxDecoration(
                        gradient: AppTheme.brandGradient,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Icon(doc.icon, color: Colors.white, size: 26),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'LEGAL',
                            style: Theme.of(context).textTheme.labelSmall
                                ?.copyWith(
                                  color: AppColors.primary,
                                  letterSpacing: 1.6,
                                ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            doc.title,
                            style: Theme.of(context).textTheme.headlineMedium
                                ?.copyWith(fontWeight: FontWeight.w800),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                Text(
                  doc.summary,
                  style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                    color: AppColors.textSecondary,
                    height: 1.7,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  'Last updated: December 27, 2026',
                  style: Theme.of(
                    context,
                  ).textTheme.labelSmall?.copyWith(color: AppColors.textMuted),
                ),
                const SizedBox(height: 32),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(28),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(color: AppColors.border),
                    boxShadow: AppTheme.cardShadow,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      for (var i = 0; i < doc.sections.length; i++) ...[
                        if (i > 0)
                          const Padding(
                            padding: EdgeInsets.symmetric(vertical: 22),
                            child: Divider(height: 1),
                          ),
                        _LegalSectionBlock(section: doc.sections[i]),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 28),
                Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: [
                    OutlinedButton.icon(
                      onPressed: () => goTo(context, '/'),
                      icon: const Icon(Icons.home_outlined, size: 18),
                      label: const Text('Back to home'),
                    ),
                    OutlinedButton.icon(
                      onPressed: () => _openContactEmail(),
                      icon: const Icon(Icons.mail_outline_rounded, size: 18),
                      label: const Text('Contact us'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Future<void> _openContactEmail() async {
    final uri = Uri(
      scheme: 'mailto',
      path: 'phoeurnsithuon@gmail.com',
      queryParameters: {'subject': 'Telecom Club'},
    );
    try {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {
      // Ignore failures when no mail handler is available.
    }
  }
}

class _LegalSectionBlock extends StatelessWidget {
  const _LegalSectionBlock({required this.section});

  final _LegalSection section;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          section.heading,
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 10),
        for (var i = 0; i < section.paragraphs.length; i++) ...[
          if (i > 0) const SizedBox(height: 10),
          Text(
            section.paragraphs[i],
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              height: 1.7,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ],
    );
  }
}

class _LegalSection {
  const _LegalSection(this.heading, this.paragraphs);

  final String heading;
  final List<String> paragraphs;
}

class _LegalDoc {
  const _LegalDoc({
    required this.path,
    required this.icon,
    required this.title,
    required this.summary,
    required this.sections,
  });

  final String path;
  final IconData icon;
  final String title;
  final String summary;
  final List<_LegalSection> sections;
}

const String _contactEmail = 'phoeurnsithuon@gmail.com';

_LegalDoc _docFor(LegalDocument document) {
  switch (document) {
    case LegalDocument.privacy:
      return const _LegalDoc(
        path: '/privacy',
        icon: Icons.privacy_tip_outlined,
        title: 'Privacy policy',
        summary:
            'This page explains what information Telecommunication Club collects, why it is collected, and how it is handled.',
        sections: [
          _LegalSection('Information we collect', [
            'Account details you provide when registering, such as your name, email address, username and profile information. Passwords are handled by our authentication provider and are never visible to site administrators.',
            'Content you create or upload, including posts, articles, comments, ratings, bookmarks, reports and study resources such as slides and PDF files.',
            'Basic technical information needed to operate the service, such as authentication session data stored in your browser.',
          ]),
          _LegalSection('How we use information', [
            'To provide and secure user accounts, show your name and profile beside the content you publish, and let you manage your own posts, articles and profile.',
            'To display study materials, moderate community content, and respond when you contact the club.',
            'We do not sell personal information or use it for advertising.',
          ]),
          _LegalSection('Storage and sharing', [
            'Data is stored using Supabase (database, authentication and file storage). Public content such as published articles, community posts, comments and uploaded resources is visible to other visitors.',
            'Your email address is not shown publicly. Sign-ups made through the Join page on this site are stored locally in your own browser only.',
          ]),
          _LegalSection('Cookies and local storage', [
            'The site uses browser storage to keep you signed in and to remember your local membership sign-up. You can clear this data at any time through your browser settings.',
          ]),
          _LegalSection('Your choices', [
            'You can edit your profile, delete content you own, or contact us to request help with your account or data. For privacy questions, email $_contactEmail.',
          ]),
        ],
      );
    case LegalDocument.terms:
      return const _LegalDoc(
        path: '/terms',
        icon: Icons.gavel_rounded,
        title: 'Terms of use',
        summary:
            'By using Telecommunication Club you agree to use the site respectfully and lawfully. These terms describe the basic rules of the service.',
        sections: [
          _LegalSection('Educational purpose', [
            'Telecommunication Club is a free learning hub for telecom engineering students, engineers and anyone interested in how networks work. Content is provided for general study and reference.',
            'Subjects, chapters, lessons and uploaded materials are community-maintained and may contain mistakes or become out of date. Always verify important technical information against authoritative sources before relying on it.',
          ]),
          _LegalSection('Accounts', [
            'You are responsible for the activity under your account and for keeping your login details secure. Provide accurate information and do not impersonate another person.',
            'Engineers and administrators may upload study resources and manage curriculum content. Only upload material you created or have permission to share.',
          ]),
          _LegalSection('Your content', [
            'You keep ownership of the posts, articles, comments and files you publish. By posting or uploading, you give the site permission to store and display that content to operate the learning hub.',
            'We may remove content or restrict accounts that break the code of conduct, infringe copyright, or disrupt the site.',
          ]),
          _LegalSection('No warranty', [
            'The service is provided "as is" without warranties of any kind. We do not guarantee that the site will always be available, error-free or free of harmful components, and we are not liable for losses arising from use of the site.',
          ]),
          _LegalSection('Changes and contact', [
            'These terms may be updated as the site grows. Continued use after an update means you accept the revised terms. Questions can be sent to $_contactEmail.',
          ]),
        ],
      );
    case LegalDocument.codeOfConduct:
      return const _LegalDoc(
        path: '/code-of-conduct',
        icon: Icons.handshake_outlined,
        title: 'Code of conduct',
        summary:
            'Telecommunication Club is a shared space for learning. Everyone who posts, comments, uploads or joins is expected to keep it respectful and useful.',
        sections: [
          _LegalSection('Be respectful', [
            'Treat members with courtesy, even when you disagree. Harassment, insults, discrimination, threats and personal attacks are not allowed.',
          ]),
          _LegalSection('Share responsibly', [
            'Post content related to telecommunications, engineering study and club activities. Do not spam, advertise unrelated products, or share malware, phishing links or private information about others.',
            'When uploading slides, PDFs or articles, share only material you own or are allowed to distribute, and credit the original source where appropriate.',
          ]),
          _LegalSection('Academic integrity', [
            'Use the resource library to learn and practise. Do not present uploaded solutions or notes as your own work where your course rules forbid it.',
          ]),
          _LegalSection('Reporting and moderation', [
            'Use the report action on posts, comments and articles to flag content that breaks these rules. Administrators may edit, hide or remove content and may suspend accounts when needed.',
            'To report a concern privately, email $_contactEmail. Include a link to the content and a short description of the issue.',
          ]),
        ],
      );
  }
}
